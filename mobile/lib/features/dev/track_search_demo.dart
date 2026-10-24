import 'package:flutter/material.dart';

import '../../data/track.dart';
import '../search/track_search_host.dart';
import '../search/track_search_sheet.dart';

/// The songs of the Figma frames (the covers are not drawn: the app shows a music
/// note). For us (the developers) only: the tests of the track search look use
/// them to compare the rows with Figma. (Since 3.2 the style guide opens the live
/// search, with the real songs.)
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

/// Opens the live track search from the style guide (the real backend and Deezer).
/// *Add* only pretends: it waits a moment and says that the song was added (no
/// event or playlist exists yet).
Future<void> showTrackSearchDemo(BuildContext context) {
  return showTrackSearchSheet(
    context,
    targetName: 'Sunday Rooftop Session',
    onAdd: (track) async {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      return AddOutcome.added;
    },
  );
}
