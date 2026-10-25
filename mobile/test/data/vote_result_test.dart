import 'package:app/data/vote_result.dart';
import 'package:flutter_test/flutter_test.dart';

// What the backend says after a vote (mini phase 4.15): `{track_id, new_score,
// my_vote}`, as `POST events/{id}/tracks/{rowId}/vote/` answers (read on 2026-10-25).

void main() {
  test('reads the answer of the real backend', () {
    final result = VoteResult.fromAnswer({
      'track_id': '804baef8-ed1e-4836-a5bd-7f51afa55ecc',
      'new_score': 13,
      'my_vote': 1,
    })!;

    expect(result.trackId, '804baef8-ed1e-4836-a5bd-7f51afa55ecc');
    expect(result.newScore, 13);
    expect(result.myVote, 1);
  });

  test('a vote taken back is 0, a vote down is -1', () {
    expect(
      VoteResult.fromAnswer({'track_id': 'a', 'new_score': 12, 'my_vote': 0})!
          .myVote,
      0,
    );
    expect(
      VoteResult.fromAnswer({'track_id': 'a', 'new_score': 11, 'my_vote': -1})!
          .myVote,
      -1,
    );
  });

  test('a vote that is not 1, -1 or 0 is 0', () {
    expect(
      VoteResult.fromAnswer({'track_id': 'a', 'new_score': 1, 'my_vote': 7})!
          .myVote,
      0,
    );
    expect(
      VoteResult.fromAnswer({'track_id': 'a', 'new_score': 1, 'my_vote': 'x'})!
          .myVote,
      0,
    );
    expect(VoteResult.fromAnswer({'track_id': 'a', 'new_score': 1})!.myVote, 0);
  });

  test('a score that is a number with a point is cut', () {
    expect(
      VoteResult.fromAnswer({'track_id': 'a', 'new_score': 4.0, 'my_vote': 1})!
          .newScore,
      4,
    );
  });

  test('a negative score is allowed', () {
    expect(
      VoteResult.fromAnswer({'track_id': 'a', 'new_score': -2, 'my_vote': -1})!
          .newScore,
      -2,
    );
  });

  test('an answer that is not a vote is null', () {
    expect(VoteResult.fromAnswer(null), isNull);
    expect(VoteResult.fromAnswer('x'), isNull);
    expect(VoteResult.fromAnswer(<Object?>[]), isNull);
    expect(VoteResult.fromAnswer({'new_score': 1}), isNull);
    expect(VoteResult.fromAnswer({'track_id': '', 'new_score': 1}), isNull);
    expect(VoteResult.fromAnswer({'track_id': '  ', 'new_score': 1}), isNull);
    expect(VoteResult.fromAnswer({'track_id': 5, 'new_score': 1}), isNull);
    expect(VoteResult.fromAnswer({'track_id': 'a'}), isNull);
    expect(VoteResult.fromAnswer({'track_id': 'a', 'new_score': 'x'}), isNull);
  });

  test('the id is trimmed', () {
    expect(
      VoteResult.fromAnswer({'track_id': ' a ', 'new_score': 1})!.trackId,
      'a',
    );
  });
}
