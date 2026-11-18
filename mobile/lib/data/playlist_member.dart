import 'playlist.dart';

class PlaylistMember {
  const PlaylistMember({
    required this.id,
    required this.userId,
    required this.name,
    this.avatarUrl,
    this.premium = false,
    required this.role,
  });

  final String id;

  final String userId;

  final String name;

  final String? avatarUrl;

  final bool premium;

  final PlaylistRole role;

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

  String get initial {
    final text = name.trim();
    return text.isEmpty
        ? '?'
        : String.fromCharCode(text.runes.first).toUpperCase();
  }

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
