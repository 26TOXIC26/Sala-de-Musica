import 'friendship.dart';
import 'person.dart';

enum Relation { none, friends, requested, asked, declined }

class FriendsData {
  const FriendsData(this.rows);

  final List<Friendship> rows;

  List<Person> get friends {
    return [
      for (final row in rows)
        if (row.status == FriendshipStatus.accepted) row.person,
    ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  List<Friendship> get received => _waiting(sentByMe: false);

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

  Friendship? requestFrom(String personId) {
    for (final row in received) {
      if (row.person.id == personId) return row;
    }
    return null;
  }

  FriendsData withRow(Friendship row) => FriendsData([...rows, row]);

  FriendsData withStatus(String friendshipId, FriendshipStatus status) {
    return FriendsData([
      for (final row in rows)
        if (row.id == friendshipId) row.withStatus(status) else row,
    ]);
  }
}
