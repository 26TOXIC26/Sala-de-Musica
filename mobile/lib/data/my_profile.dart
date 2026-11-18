import 'package:flutter/foundation.dart' show listEquals;

import 'plan.dart';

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

  final String email;

  final String displayName;

  final String? avatarUrl;

  final String publicBio;
  final String friendsOnlyBio;
  final String privateNotes;

  final List<String> musicPreferences;

  final Plan? plan;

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

  @override
  String toString() => 'MyProfile($displayName, private texts hidden)';
}
