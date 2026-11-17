import 'dart:convert';

import 'package:app/app/router/app_routes.dart';
import 'package:app/data/pending_change.dart';
import 'package:app/data/pending_queue.dart';
import 'package:app/data/track.dart';
import 'package:app/features/playlists/playlist_editor_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// Bonus VI.4, *Offline Mode*: the editor of a playlist opens without the server, from the copy
// that the phone saved, and a song that the user added offline says that it waits to sync.

const _id = 'bc1cc07a-3f31-418b-8019-ea0094138a6c';

/// The preferences of a phone that opened this playlist a minute ago, and where the user then
/// added *Blinding Lights* without the server.
Future<SharedPreferences> _phone() {
  final saved = DateTime.now().toIso8601String();
  final waiting = PendingChange.add(
    id: 'waiting-1',
    playlistId: _id,
    playlistTitle: 'Late Night Coding Radio',
    track: const Track(
      id: '900',
      title: 'Blinding Lights',
      artist: 'The Weeknd',
      durationSec: 200,
    ),
    createdAt: DateTime.now(),
  );
  return fakePreferences({
    'offline.cache.playlist.$_id': jsonEncode({
      'savedAt': saved,
      'data': samplePlaylist(),
    }),
    'offline.cache.members.$_id': jsonEncode({
      'savedAt': saved,
      'data': [samplePlaylistMember()],
    }),
    pendingQueueKey: jsonEncode([waiting.toJson()]),
  });
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets(
    'the editor opens from the saved copy, with the song that waits to sync',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      // `pumpApp` gives a server that is off after the check of the login at the start.
      await pumpApp(
        tester,
        location: AppRoutes.playlistEditorFor(_id),
        preferences: await _phone(),
        // This test looks at the red strip.
        announceConnection: true,
      );

      expect(find.byType(PlaylistEditorPage), findsOneWidget);
      // The three songs of the copy, and the one that waits, at the end.
      expect(find.text('Resonance'), findsOneWidget);
      expect(find.text('Midnight City'), findsOneWidget);
      expect(find.text('Strobe'), findsOneWidget);
      expect(find.text('Blinding Lights'), findsOneWidget);
      // Only that song says that it waits (the others say who added them).
      expect(find.text('Waiting to sync'), findsOneWidget);
      expect(find.textContaining('Added by'), findsWidgets);
      // The red strip of the app says what is going on.
      expect(
        find.text("You're offline · 1 change waiting to sync"),
        findsOneWidget,
      );
    },
  );
}
