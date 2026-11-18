import 'playlist.dart';

/// One person of a playlist, as `GET playlists/{id}/members/` gives it: the creator first,
/// then the editors, then the viewers (the backend does the sorting).
class PlaylistMember {
  const PlaylistMember({
    required this.id,
    required this.userId,
    required this.name,
    this.avatarUrl,
    this.premium = false,
    required this.role,
  });

  /// The id of the row of the membership (the address of a change of role needs it).
  final String id;

  /// The id of the person.
  final String userId;

  final String name;

  /// The address of the picture of the person, or `null` when there is none.
  final String? avatarUrl;

  /// `true` when the person is on the Premium offer (bonus VI.3): the ring of the primary color.
  final bool premium;

  final PlaylistRole role;

  /// The same person with another role (the owner changed it).
  PlaylistMember withRole(PlaylistRole role) {
    return PlaylistMember(
      id: id,
      userId: userId,
      name: name,
      avatarUrl: avatarUrl,
      premium: premium,
      role: role,
    );
  }

  /// The first letter of the name, in capital: the face of the person in the stack of the
  /// editor (`?` for a name with no letter).
  String get initial {
    final text = name.trim();
    return text.isEmpty
        ? '?'
        : String.fromCharCode(text.runes.first).toUpperCase();
  }

  /// Reads one member. Gives `null` when the row has no id or no role that this app knows
  /// (OWNER, EDITOR or VIEWER). A name that is not written is *Someone*.
  static PlaylistMember? fromAnswer(Object? body) {
    if (body is! Map) return null;
    final id = _text(body['id']).trim();
    final role = PlaylistRole.fromAnswer(body['role']);
    if (id.isEmpty || role == null) return null;
    final name = _text(body['user_name']).trim();
    final avatar = _text(body['user_avatar']).trim();
    return PlaylistMember(
      id: id,
      userId: _text(body['user']).trim(),
      name: name.isEmpty ? 'Someone' : name,
      avatarUrl: avatar.isEmpty ? null : avatar,
      premium: body['user_is_premium'] == true,
      role: role,
    );
  }
}

String _text(Object? value) => value is String ? value : '';
