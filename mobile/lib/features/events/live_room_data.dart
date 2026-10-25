import 'package:flutter/painting.dart';

/// One song of the queue, as the live room shows it.
class LiveRoomTrack {
  const LiveRoomTrack({
    required this.title,
    required this.artist,
    this.cover,
    required this.votes,
    this.isMine = false,
  });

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
    required this.isPublic,
    this.statusLabel = 'LIVE ROOM',
    this.votingLabel,
    this.top,
    this.queue = const [],
  });

  final String title;
  final String hostName;
  final bool isPublic;

  /// The word in the chip above the title (`LIVE ROOM`).
  final String statusLabel;

  /// The line under the meta line (`Voting active`), or `null` for none.
  final String? votingLabel;

  /// The song with the most votes: the big card shows it. `null` hides the card.
  final LiveRoomTrack? top;

  /// The songs of the queue, the best first.
  final List<LiveRoomTrack> queue;

  /// The room of the Figma frame `1:1355`, for the page until mini phase 4.14 loads
  /// the real room (the host, the tracks and the numbers are the ones of the frame).
  static const LiveRoomData sample = LiveRoomData(
    title: 'Sunday Rooftop Session',
    hostName: 'Maya Lin',
    isPublic: true,
    votingLabel: 'Voting active',
    top: LiveRoomTrack(
      title: 'Daylight',
      artist: 'Harry Styles (BADBADNOTGOOD Rework)',
      cover: AssetImage('assets/images/room_daylight.jpg'),
      votes: 24,
    ),
    queue: [
      LiveRoomTrack(
        title: 'Borderline',
        artist: 'Tame Impala',
        cover: AssetImage('assets/images/room_borderline.jpg'),
        votes: 24,
        isMine: true,
      ),
      LiveRoomTrack(
        title: 'Telepatía',
        artist: 'Kali Uchis',
        cover: AssetImage('assets/images/room_telepatia.jpg'),
        votes: 19,
      ),
      LiveRoomTrack(
        title: 'Redbone',
        artist: 'Childish Gambino',
        cover: AssetImage('assets/images/room_redbone.jpg'),
        votes: 14,
      ),
    ],
  );
}
