import 'person.dart';

/// Where a friend request is: waiting for an answer, accepted, or refused.
enum FriendshipStatus { pending, accepted, rejected, unknown }

/// One row of `GET users/friendships/`, seen from the user who is logged in: the
/// *other* person, and where the friendship is.
///
/// The backend gives the two users of the row as `sender` and `receiver`, each
/// with a name and a picture. The user who is logged in is one of them; the other
/// one is the [person].
class Friendship {
  const Friendship({
    required this.id,
    required this.person,
    required this.status,
    required this.iAmSender,
    this.createdAt,
  });

  final String id;

  /// The other user.
  final Person person;

  final FriendshipStatus status;

  /// `true` when the user who is logged in sent the request.
  final bool iAmSender;

  /// When the request was made, or `null` when the backend did not say.
  final DateTime? createdAt;

  /// The same friendship with another [status] (the request was answered).
  Friendship withStatus(FriendshipStatus status) {
    return Friendship(
      id: id,
      person: person,
      status: status,
      iAmSender: iAmSender,
      createdAt: createdAt,
    );
  }

  /// Reads one row of the answer. [myId] is the id of the user who is logged in:
  /// it tells which of the two users is the other one. Gives `null` when the row
  /// is not a friendship of this user (no id, or neither side is [myId]).
  ///
  /// The names and pictures are read with care: a name that is not written is
  /// "Someone", a picture that is not written is no picture, a value of the wrong
  /// type is ignored.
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

  /// An id is a text (a number is read as its text too).
  static String _idText(Object? value) {
    if (value is String) return value;
    if (value is num) return value.toString();
    return '';
  }

  /// A name or a picture address is a text; anything else is not written.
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
