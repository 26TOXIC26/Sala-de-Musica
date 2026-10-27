import 'package:flutter/widgets.dart';

/// One song of the sample list of the editor.
class SampleEditorTrack {
  const SampleEditorTrack({
    required this.title,
    required this.artist,
    required this.length,
    required this.added,
    this.isRecent = false,
    required this.cover,
  });

  final String title;
  final String artist;
  final String length;
  final String added;
  final bool isRecent;
  final ImageProvider cover;
}

/// What the editor shows **for now** (mini phase 5.8, the look): the words and the pictures of
/// the Figma frame `1:2`. The real playlist comes in 5.9, and this file goes away then (the
/// tests keep their own copy).
class EditorSample {
  const EditorSample._();

  static const String title = 'Late Night Synthesis';
  static const String curator = 'Maya';
  static const String tracksText = '28 tracks';
  static const String durationText = '1 hr 54 min';
  static const String membersText = '5 Members';
  static const List<String> initials = ['M', 'S', 'J', 'D'];
  static const int moreCount = 2;
  static const ImageProvider cover = AssetImage(
    'assets/images/editor_cover.jpg',
  );

  static const List<SampleEditorTrack> tracks = [
    SampleEditorTrack(
      title: 'Nightcall',
      artist: 'Kavinsky',
      length: '4:18',
      added: 'Added by Sara 2m ago',
      isRecent: true,
      cover: AssetImage('assets/images/editor_track_1.jpg'),
    ),
    SampleEditorTrack(
      title: 'Resonance',
      artist: 'HOME',
      length: '3:32',
      added: 'Added by Devon',
      cover: AssetImage('assets/images/editor_track_2.jpg'),
    ),
    SampleEditorTrack(
      title: 'Midnight City',
      artist: 'M83',
      length: '4:03',
      added: 'Added by Julian',
      cover: AssetImage('assets/images/editor_track_3.jpg'),
    ),
    SampleEditorTrack(
      title: 'Awake',
      artist: 'Tycho',
      length: '4:43',
      added: 'Added by You',
      cover: AssetImage('assets/images/editor_track_4.jpg'),
    ),
  ];
}
