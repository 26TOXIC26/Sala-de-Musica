import 'friendship.dart';
import 'person.dart';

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
  /// shown: the sender is not told.)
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

  /// The same data with the status of one row changed (a request was answered).
  FriendsData withStatus(String friendshipId, FriendshipStatus status) {
    return FriendsData([
      for (final row in rows)
        if (row.id == friendshipId) row.withStatus(status) else row,
    ]);
  }
}
