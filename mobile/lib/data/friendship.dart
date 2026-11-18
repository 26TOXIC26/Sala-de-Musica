import 'person.dart';

enum FriendshipStatus { pending, accepted, rejected, unknown }

class Friendship {
  const Friendship({
    required this.id,
    required this.person,
    required this.status,
    required this.iAmSender,
    this.createdAt,
  });

  final String id;

  final Person person;

  final FriendshipStatus status;

  final bool iAmSender;

  final DateTime? createdAt;

  Friendship withStatus(FriendshipStatus status) {
    return Friendship(
      id: id,
      person: person,
      status: status,
      iAmSender: iAmSender,
      createdAt: createdAt,
    );
  }

  static Friendship? fromAnswer(Object? body, {required String myId}) {
    if (body is! Map) return null;
    final id = _idText(body['id']);
    final sender = _idText(body['sender']);
    final receiver = _idText(body['receiver']);
    if (id.isEmpty || myId.isEmpty) return null;

    final String side;
    if (sender == myId) {
      side = 'receiver';
    } else if (receiver == myId) {
      side = 'sender';
    } else {
      return null;
    }
    final otherId = side == 'receiver' ? receiver : sender;
    if (otherId.isEmpty) return null;

    final name = _text(body['${side}_name']).trim();
    final picture = _text(body['${side}_avatar']).trim();
    return Friendship(
      id: id,
      person: Person(
        id: otherId,
        name: name.isEmpty ? 'Someone' : name,
        avatarUrl: picture.isEmpty ? null : picture,
        premium: body['${side}_is_premium'] == true,
      ),
      status: _statusOf(body['status']),
      iAmSender: sender == myId,
      createdAt: DateTime.tryParse(_text(body['created_at'])),
    );
  }

  static FriendshipStatus _statusOf(Object? value) {
    switch (value is String ? value.toUpperCase() : '') {
      case 'PENDING':
        return FriendshipStatus.pending;
      case 'ACCEPTED':
        return FriendshipStatus.accepted;
      case 'REJECTED':
        return FriendshipStatus.rejected;
    }
    return FriendshipStatus.unknown;
  }

  static String _idText(Object? value) {
    if (value is String) return value;
    if (value is num) return value.toString();
    return '';
  }

  static String _text(Object? value) => value is String ? value : '';

  @override
  bool operator ==(Object other) {
    return other is Friendship &&
        other.id == id &&
        other.person == person &&
        other.status == status &&
        other.iAmSender == iAmSender &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode => Object.hash(id, person, status, iAmSender, createdAt);

  @override
  String toString() => 'Friendship(${person.name}, ${status.name})';
}
