import 'package:flutter/painting.dart';

import '../../core/format/event_time_text.dart';
import '../../data/event_room.dart';
import '../../data/queue_track.dart';

/// One song of the queue, as the live room shows it.
class LiveRoomTrack {
  const LiveRoomTrack({
    this.id = '',
    this.trackId = '',
    required this.title,
    required this.artist,
    this.cover,
    required this.votes,
    this.isMine = false,
  });

  /// The id of the row of the queue (the vote address needs it).
  final String id;

  /// The Deezer id of the track.
  final String trackId;

  final String title;
  final String artist;

  /// The cover. `null` shows a music note on a dark tile.
  final ImageProvider? cover;

  /// The score of the song.
  final int votes;

  /// Did the user vote for this song? (The vote button is cyan then.)
  final bool isMine;
}

/// What the live room shows: the room, the song at the top, and the queue.
class LiveRoomData {
  const LiveRoomData({
    required this.title,
    required this.hostName,
    this.hostId,
    required this.isPublic,
    this.statusLabel = 'LIVE ROOM',
    this.votingLabel,
    this.canVote = true,
    this.top,
    this.queue = const [],
  });

  final String title;
  final String hostName;

  /// The id of the host (the name in the header opens their profile), or `null`.
  final String? hostId;
  final bool isPublic;

  /// The word in the chip above the title (`LIVE ROOM`).
  final String statusLabel;

  /// The line under the meta line (`Voting active`), or `null` for none.
  final String? votingLabel;

  /// Whether the current user is eligible to vote in this room.
  final bool canVote;

  /// The song with the most votes: the big card shows it. `null` hides the card.
  final LiveRoomTrack? top;

  /// The songs of the queue, the best first.
  final List<LiveRoomTrack> queue;

  /// What the page shows for [event] and its ranked [queue], at the time [now].
  ///
  /// The chip says *LIVE ROOM* inside the time window (and for an event with no window),
  /// *UPCOMING* before it and *ENDED* after it; the line under the host says *Voting
  /// active*, *Starts in 40m* or *Voting closed*. The song with the most votes is the
  /// big card (the backend has no *playing now*, plan 5.6) and the whole queue is the
  /// list.
  factory LiveRoomData.fromRoom(
    EventRoom event,
    List<QueueTrack> queue, {
    required DateTime now,
    String? myUserId,
    bool isAcceptedOverride = false,
  }) {
    final tracks = [
      for (final track in queue)
        LiveRoomTrack(
          id: track.id,
          trackId: track.trackId,
          title: track.title,
          artist: track.artist,
          cover: track.artworkUrl == null
              ? null
              : NetworkImage(track.artworkUrl!),
          votes: track.score,
          isMine: track.isMine,
        ),
    ];
    final ended = event.hasEnded(now);
    final live = event.isLive(now);
    final isCreator = myUserId != null && event.creatorId == myUserId;
    final isAccepted = event.isAccepted || isAcceptedOverride;
    final needsAcceptedInvite = !event.isPublic || event.requiresInviteLicense;
    final canVote =
        !ended &&
        (!needsAcceptedInvite || isCreator || isAccepted) &&
        (isAccepted || isCreator || event.canVote);
    return LiveRoomData(
      title: event.title,
      hostName: event.creatorName,
      hostId: event.creatorId,
      isPublic: event.isPublic,
      statusLabel: ended
          ? 'ENDED'
          : live
          ? 'LIVE ROOM'
          : 'UPCOMING',
      votingLabel: ended
          ? 'Voting closed'
          : !canVote && needsAcceptedInvite
          ? 'Invited guests only'
          : live
          ? 'Voting active'
          : startsInText(
              start: event.windowStart,
              end: event.windowEnd,
              now: now,
            ),
      canVote: canVote,
      top: tracks.isEmpty ? null : tracks.first,
      queue: tracks,
    );
  }
}
