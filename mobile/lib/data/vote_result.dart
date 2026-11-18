class VoteResult {
  const VoteResult({
    required this.trackId,
    required this.newScore,
    required this.myVote,
  });

  final String trackId;

  final int newScore;

  final int myVote;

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
