import 'package:flutter/painting.dart';

import '../../core/format/event_time_text.dart';
import '../../data/event_room.dart';
import '../../data/queue_track.dart';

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

  final String id;

  final String trackId;

  final String title;
  final String artist;

  final ImageProvider? cover;

  final int votes;

  final bool isMine;
}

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

  final String? hostId;
  final bool isPublic;

  final String statusLabel;

  final String? votingLabel;

  final bool canVote;

  final LiveRoomTrack? top;

  final List<LiveRoomTrack> queue;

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
