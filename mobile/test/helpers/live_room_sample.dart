import 'package:app/features/events/live_room_data.dart';
import 'package:flutter/painting.dart';

const liveRoomSample = LiveRoomData(
  title: 'Sunday Rooftop Session',
  hostName: 'Maya Lin',
  isPublic: true,
  votingLabel: 'Voting active',
  top: LiveRoomTrack(
    id: 't1',
    title: 'Daylight',
    artist: 'Harry Styles (BADBADNOTGOOD Rework)',
    cover: AssetImage('assets/images/event_cover_live.jpg'),
    votes: 24,
  ),
  queue: [
    LiveRoomTrack(
      id: 't1',
      title: 'Borderline',
      artist: 'Tame Impala',
      cover: AssetImage('assets/images/event_host_1.jpg'),
      votes: 24,
      isMine: true,
    ),
    LiveRoomTrack(
      id: 't2',
      title: 'Telepatía',
      artist: 'Kali Uchis',
      cover: AssetImage('assets/images/event_popular_1.jpg'),
      votes: 19,
    ),
    LiveRoomTrack(
      id: 't3',
      title: 'Redbone',
      artist: 'Childish Gambino',
      cover: AssetImage('assets/images/event_popular_2.jpg'),
      votes: 14,
    ),
  ],
);
