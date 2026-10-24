import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../data/track.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../search/track_search_sheet.dart';
import '../search/track_search_view.dart';

/// The songs of the Figma frames (the covers are not drawn: the app shows a music
/// note). For us (the developers) only: the style guide opens the track search
/// with them, so we can compare the sheet with Figma. The live search (3.2) uses
/// the real songs.
const sampleTracks = [
  Track(
    id: 'get-lucky',
    title: 'Get Lucky',
    artist: 'Daft Punk',
    album: 'Random Access Memories',
    durationSec: 369,
    previewUrl: 'https://example.com/get-lucky.mp3',
  ),
  Track(
    id: 'one-more-time',
    title: 'One More Time',
    artist: 'Daft Punk',
    album: 'Discovery',
    durationSec: 320,
    previewUrl: 'https://example.com/one-more-time.mp3',
  ),
  Track(
    id: 'instant-crush',
    title: 'Instant Crush',
    artist: 'Daft Punk',
    album: 'Random Access Memories',
    durationSec: 337,
    previewUrl: 'https://example.com/instant-crush.mp3',
  ),
  Track(
    id: 'harder-better',
    title: 'Harder, Better, Faster, Stronger',
    artist: 'Daft Punk',
    album: 'Discovery',
    durationSec: 225,
    previewUrl: 'https://example.com/harder-better.mp3',
  ),
  Track(
    id: 'digital-love',
    title: 'Digital Love',
    artist: 'Daft Punk',
    album: 'Discovery',
    durationSec: 301,
    previewUrl: 'https://example.com/digital-love.mp3',
  ),
  Track(
    id: 'around-the-world',
    title: 'Around the World',
    artist: 'Daft Punk',
    album: 'Homework',
    durationSec: 429,
    previewUrl: 'https://example.com/around-the-world.mp3',
  ),
  Track(
    id: 'lose-yourself',
    title: 'Lose Yourself to Dance',
    artist: 'Daft Punk',
    album: 'Random Access Memories',
    durationSec: 353,
    previewUrl: 'https://example.com/lose-yourself.mp3',
  ),
];

/// Opens the track search with the sample songs (no backend).
Future<void> showTrackSearchDemo(BuildContext context) {
  return showAppBottomSheet<void>(
    context: context,
    topGap: 100,
    builder: (context) => TrackSearchSheet(
      onProfile: () => context.go(AppRoutes.profile),
      child: const _TrackSearchDemo(),
    ),
  );
}

/// Holds what the user typed and what the sample search answers: *daft* shows the
/// 7 songs, any other text shows *No songs found*, an empty box shows the start.
/// *Add* on a song puts it in the queue; *Add* on *Get Lucky* pretends that the
/// backend says *already in the queue*, so the banner shows and the row stays.
class _TrackSearchDemo extends StatefulWidget {
  const _TrackSearchDemo();

  @override
  State<_TrackSearchDemo> createState() => _TrackSearchDemoState();
}

class _TrackSearchDemoState extends State<_TrackSearchDemo> {
  final _box = TextEditingController();
  final Set<String> _added = {'one-more-time'};
  bool _banner = false;

  @override
  void dispose() {
    _box.dispose();
    super.dispose();
  }

  String get _query => _box.text.trim();

  TrackSearchPhase get _phase {
    if (_query.isEmpty) return TrackSearchPhase.start;
    return _query.toLowerCase().contains('daft')
        ? TrackSearchPhase.results
        : TrackSearchPhase.none;
  }

  void _setText(String text) {
    _box.text = text;
    _box.selection = TextSelection.collapsed(offset: text.length);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return TrackSearchView(
      targetName: 'Sunday Rooftop Session',
      controller: _box,
      phase: _phase,
      query: _query,
      recent: const ['Daft Punk', 'Tame Impala', 'M83'],
      tracks: sampleTracks,
      addedIds: _added,
      showQueuedBanner: _banner,
      onChanged: (_) => setState(() => _banner = false),
      onRecentTap: _setText,
      onPlay: (_) {},
      onAdd: (track) => setState(() {
        // *Get Lucky* is the song that the backend "already has": the banner shows
        // and the row stays as it is (the frame `17:49663`).
        if (track.id == 'get-lucky') {
          _banner = true;
        } else {
          _added.add(track.id);
          _banner = false;
        }
      }),
      onGoToQueue: () => setState(() => _banner = false),
    );
  }
}
