/// What the backend says after a vote: `POST events/{id}/tracks/{trackId}/vote/`
/// answers `{track_id, new_score, my_vote}`.
class VoteResult {
  const VoteResult({
    required this.trackId,
    required this.newScore,
    required this.myVote,
  });

  /// The id of the row of the queue that was voted for.
  final String trackId;

  /// The score of the song now, with every vote of every user.
  final int newScore;

  /// What the user has now: 1 (a vote up), -1 (a vote down) or 0 (no vote: the user
  /// tapped the same button twice).
  final int myVote;

  /// Reads the answer. Gives `null` when it is not an answer of a vote (no id, or a
  /// score that is not a number). A vote that is not 1 or -1 is 0.
  static VoteResult? fromAnswer(Object? body) {
    if (body is! Map) return null;
    final id = body['track_id'];
    final score = body['new_score'];
    final vote = body['my_vote'];
    if (id is! String || id.trim().isEmpty || score is! num) return null;
    return VoteResult(
      trackId: id.trim(),
      newScore: score.toInt(),
      myVote: vote is num && (vote == 1 || vote == -1) ? vote.toInt() : 0,
    );
  }
}
