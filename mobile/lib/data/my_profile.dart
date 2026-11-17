import 'package:flutter/foundation.dart' show listEquals;

import 'plan.dart';

/// The profile of the user who is logged in, as `GET users/me/` gives it.
///
/// The backend keeps 3 texts, one for each layer of the subject: the public bio
/// (everybody can read it), the friends-only bio (the accepted friends), and the
/// private notes (only the user). The music taste is a list of genre names. Only
/// this endpoint gives all of them; what another user sees is cut by the backend.
class MyProfile {
  const MyProfile({
    required this.id,
    required this.email,
    required this.displayName,
    this.avatarUrl,
    this.publicBio = '',
    this.friendsOnlyBio = '',
    this.privateNotes = '',
    this.musicPreferences = const [],
    this.plan,
  });

  final String id;

  /// The email of the account. It cannot be changed (the backend ignores it).
  final String email;

  final String displayName;

  /// The address of the picture, or `null` when the user has none. It is the photo that
  /// the user sent (`PUT users/me/avatar/`, mini phase 8.1: an address on the same host
  /// as the API), or a web address (the picture of Google).
  final String? avatarUrl;

  /// A text that is not written is an empty text (never `null`): the page does
  /// not need to ask twice.
  final String publicBio;
  final String friendsOnlyBio;
  final String privateNotes;

  /// The names of the genres, in the order that the user put them.
  final List<String> musicPreferences;

  /// The offer of the user, Free or Premium (bonus VI.3). `null` when the backend did not say (an
  /// older backend): the app then shows nothing about it and lets the backend decide.
  final Plan? plan;

  /// Reads the answer of `GET users/me/`.
  ///
  /// The backend sends `null` for a text that was never written, and a list for
  /// the genres. A value of another type is ignored (an empty text, no genre),
  /// so a strange answer never crashes the page. Gives `null` when the answer is
  /// not a profile at all (no `id` or no `email`).
  static MyProfile? fromAnswer(Object? body) {
    if (body is! Map) return null;
    final id = _text(body['id']);
    final email = _text(body['email']);
    if (id.isEmpty || email.isEmpty) return null;

    final avatar = _text(body['avatar_url']).trim();
    final genres = body['music_preferences'];
    return MyProfile(
      id: id,
      email: email,
      displayName: _text(body['display_name']),
      avatarUrl: avatar.isEmpty ? null : avatar,
      publicBio: _text(body['public_bio']),
      friendsOnlyBio: _text(body['friends_only_bio']),
      privateNotes: _text(body['private_notes']),
      musicPreferences: genres is List
          ? [
              for (final genre in genres)
                if (genre is String && genre.trim().isNotEmpty) genre.trim(),
            ]
          : const [],
      plan: Plan.fromApi(body['plan']),
    );
  }

  static String _text(Object? value) => value is String ? value : '';

  @override
  bool operator ==(Object other) {
    return other is MyProfile &&
        other.id == id &&
        other.email == email &&
        other.displayName == displayName &&
        other.avatarUrl == avatarUrl &&
        other.publicBio == publicBio &&
        other.friendsOnlyBio == friendsOnlyBio &&
        other.privateNotes == privateNotes &&
        other.plan == plan &&
        listEquals(other.musicPreferences, musicPreferences);
  }

  @override
  int get hashCode => Object.hash(
    id,
    email,
    displayName,
    avatarUrl,
    publicBio,
    friendsOnlyBio,
    privateNotes,
    plan,
    Object.hashAll(musicPreferences),
  );

  /// The private notes must not end in a log by mistake.
  @override
  String toString() => 'MyProfile($displayName, private texts hidden)';
}
