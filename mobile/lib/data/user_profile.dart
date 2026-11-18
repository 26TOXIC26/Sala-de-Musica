import 'package:flutter/foundation.dart' show listEquals;

import 'person.dart';

class UserProfile {
  const UserProfile({
    required this.person,
    this.publicBio = '',
    this.genres = const [],
    this.friendsOnlyBio,
  });

  final Person person;

  bool get premium => person.premium;

  final String publicBio;

  final List<String> genres;

  final String? friendsOnlyBio;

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
        premium: body['is_premium'] == true,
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
    );
  }

  static String _text(Object? value) => value is String ? value : '';

  @override
  bool operator ==(Object other) {
    return other is UserProfile &&
        other.person == person &&
        other.publicBio == publicBio &&
        listEquals(other.genres, genres) &&
        other.friendsOnlyBio == friendsOnlyBio;
  }

  @override
  int get hashCode =>
      Object.hash(person, publicBio, Object.hashAll(genres), friendsOnlyBio);

  @override
  String toString() => 'UserProfile(${person.name})';
}
