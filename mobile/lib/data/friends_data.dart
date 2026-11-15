import 'friendship.dart';
import 'person.dart';

/// How the user stands with another person.
enum Relation {
  /// Nothing: the user can ask them to be a friend.
  none,

  /// They are friends.
  friends,

  /// The user asked them and they did not answer yet. The user cannot ask again.
  requested,

  /// They asked the user, and the user did not answer yet.
  asked,

  /// The user asked them and they refused. The user is told (the pill *Request
  /// declined*, not *Request sent* for ever) and cannot ask again: the backend
  /// refuses a second request in this direction. The one who refused can still ask.
  declined,
}

/// All the friendships of the user who is logged in, and what the Friends page
/// makes of them: the friends, the requests that wait for the user, and the
/// requests that the user sent and nobody answered.
class FriendsData {
  const FriendsData(this.rows);

  /// Every row that the backend gave (all the statuses).
  final List<Friendship> rows;

  /// The people of the accepted friendships, in the order of their names (the
  /// case does not matter).
  List<Person> get friends {
    return [
      for (final row in rows)
        if (row.status == FriendshipStatus.accepted) row.person,
    ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  /// The requests that other people sent to the user and that wait for an
  /// answer, the newest first.
  List<Friendship> get received => _waiting(sentByMe: false);

  /// The requests that the user sent and that nobody answered, the newest first.
  /// (A request that was accepted is a friend now; one that was refused is not
  /// here either: it is not waiting any more, and the person's card says
  /// *Request declined*, see [Relation.declined].)
  List<Friendship> get sent => _waiting(sentByMe: true);

  List<Friendship> _waiting({required bool sentByMe}) {
    return [
      for (final row in rows)
        if (row.status == FriendshipStatus.pending && row.iAmSender == sentByMe)
          row,
    ]..sort(_newestFirst);
  }

  static int _newestFirst(Friendship a, Friendship b) {
    final first = a.createdAt;
    final second = b.createdAt;
    if (first == null && second == null) return 0;
    if (first == null) return 1;
    if (second == null) return -1;
    return second.compareTo(first);
  }

  /// How the user stands with the person [personId].
  ///
  /// There can be two rows with the same person (one in each direction), for
  /// example when the person refused the user and then asked the user themselves.
  /// The strongest one wins, in any order of the rows: friends, then a request
  /// of the user that waits, then a request of the person that waits, then a
  /// request of the user that was refused, then nothing.
  Relation relationTo(String personId) {
    var relation = Relation.none;
    for (final row in rows) {
      if (row.person.id != personId) continue;
      if (row.status == FriendshipStatus.accepted) return Relation.friends;
      if (row.iAmSender) {
        if (row.status != FriendshipStatus.rejected) {
          relation = Relation.requested;
        } else if (relation == Relation.none) {
          relation = Relation.declined;
        }
      } else if (row.status == FriendshipStatus.pending &&
          (relation == Relation.none || relation == Relation.declined)) {
        relation = Relation.asked;
      }
    }
    return relation;
  }

  /// The request that the person [personId] sent to the user and that waits, or
  /// `null`.
  Friendship? requestFrom(String personId) {
    for (final row in received) {
      if (row.person.id == personId) return row;
    }
    return null;
  }

  /// The same data with one more row (a request that the user just sent).
  FriendsData withRow(Friendship row) => FriendsData([...rows, row]);

  /// The same data with the status of one row changed (a request was answered).
  FriendsData withStatus(String friendshipId, FriendshipStatus status) {
    return FriendsData([
      for (final row in rows)
        if (row.id == friendshipId) row.withStatus(status) else row,
    ]);
  }
}
