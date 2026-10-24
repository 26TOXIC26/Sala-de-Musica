import 'package:flutter/material.dart';

import '../player/now_playing_view.dart';
import '../player/room_context_bar.dart';
import '../player/up_next_card.dart';

/// Opens the Now Playing page from the style guide, full of the numbers of the Figma
/// frame (a song of 3:35 at 1:42, a room, a next song), so the page can be compared
/// with Figma. For us (the developers) only: the real page is `NowPlayingPage`.
Future<void> showNowPlayingDemo(BuildContext context) {
  return Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const NowPlayingDemoPage()));
}

/// The page that [showNowPlayingDemo] opens. The play button flips between play and
/// pause, and a tap or a drag on the progress line moves it; the other buttons do
/// nothing.
class NowPlayingDemoPage extends StatefulWidget {
  const NowPlayingDemoPage({super.key});

  @override
  State<NowPlayingDemoPage> createState() => _NowPlayingDemoPageState();
}

class _NowPlayingDemoPageState extends State<NowPlayingDemoPage> {
  bool _playing = true;
  Duration _position = const Duration(minutes: 1, seconds: 42);

  static void _nothing() {}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: NowPlayingView(
        title: 'Sunset Flight',
        artist: 'Arlo Parks & Ezra',
        position: _position,
        duration: const Duration(minutes: 3, seconds: 35),
        isPlaying: _playing,
        onClose: () => Navigator.of(context).pop(),
        onProfile: _nothing,
        onPlayPause: () => setState(() => _playing = !_playing),
        onSeek: (place) => setState(() => _position = place),
        room: const NowPlayingRoom(
          name: 'Sunday Rooftop Session',
          status: 'Live Sync',
          listeners: 8,
          faces: ['AP', 'EZ', 'ML'],
          moreFaces: 5,
        ),
        onVote: _nothing,
        onShuffle: _nothing,
        onPrevious: _nothing,
        onNext: _nothing,
        onRepeat: _nothing,
        onSave: _nothing,
        onShare: _nothing,
        upNext: const NowPlayingNext(
          title: 'Borderline',
          artist: 'Kadhja Bonet',
          votes: 24,
          queueSize: 14,
        ),
        onViewQueue: _nothing,
        onSuggest: _nothing,
      ),
    );
  }
}
