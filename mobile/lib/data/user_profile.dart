import 'package:flutter/foundation.dart' show listEquals;

import 'person.dart';

/// The profile of another user, as the backend shows it to the user who is logged
/// in: `GET users/search/?q=` gives a short list of them, `GET users/{id}/` gives
/// one.
///
/// The backend cuts what the user may not read: everybody gets the name, the
/// picture, the public bio, the genres and whether the account is Premium; **only a
/// friend** also gets the friends-only bio. The private notes never come.
class UserProfile {
  const UserProfile({
    required this.person,
    this.publicBio = '',
    this.genres = const [],
    this.friendsOnlyBio,
    this.premium = false,
  });

  final Person person;

  /// `true` when the account is on the Premium offer (bonus VI.3): the page draws the badge *Premium
  /// account* and the ring of the primary color around the picture. The backend only says yes or no
  /// (`is_premium`): the offer itself is for its owner. An older backend says nothing: `false`.
  final bool premium;

  /// The text that everybody can read (empty when it was never written).
  final String publicBio;

  /// The names of the genres, in the order of the user.
  final List<String> genres;

  /// The text for the friends. `null` means that the backend did not send it: the
  /// user is not a friend of this person (the page shows a lock). A text, even an
  /// empty one, means that the user is a friend.
  final String? friendsOnlyBio;

  /// Reads one profile of an answer. Gives `null` when it is not a profile (no
  /// `id`). A name that is not written is "Someone", a text that is `null` is an
  /// empty text, and a value of the wrong type is ignored.
  static UserProfile? fromAnswer(Object? body) {
    if (body is! Map) return null;
    final rawId = body['id'];
    final id = rawId is String ? rawId : (rawId is num ? rawId.toString() : '');
    if (id.isEmpty) return null;

    final name = _text(body['display_name']).trim();
    final picture = _text(body['avatar_url']).trim();
    final genres = body['music_preferences'];
    return UserProfile(
      person: Person(
        id: id,
        name: name.isEmpty ? 'Someone' : name,
        avatarUrl: picture.isEmpty ? null : picture,
      ),
      publicBio: _text(body['public_bio']).trim(),
      genres: genres is List
          ? [
              for (final genre in genres)
                if (genre is String && genre.trim().isNotEmpty) genre.trim(),
            ]
          : const [],
      friendsOnlyBio: body.containsKey('friends_only_bio')
          ? _text(body['friends_only_bio']).trim()
          : null,
      premium: body['is_premium'] == true,
    );
  }

  static String _text(Object? value) => value is String ? value : '';

  @override
  bool operator ==(Object other) {
    return other is UserProfile &&
        other.person == person &&
        other.publicBio == publicBio &&
        listEquals(other.genres, genres) &&
        other.friendsOnlyBio == friendsOnlyBio &&
        other.premium == premium;
  }

  @override
  int get hashCode => Object.hash(
    person,
    publicBio,
    Object.hashAll(genres),
    friendsOnlyBio,
    premium,
  );

  @override
  String toString() => 'UserProfile(${person.name})';
}
