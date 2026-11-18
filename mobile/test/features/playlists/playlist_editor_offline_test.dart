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

const _id = 'bc1cc07a-3f31-418b-8019-ea0094138a6c';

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

      await pumpApp(
        tester,
        location: AppRoutes.playlistEditorFor(_id),
        preferences: await _phone(),
        announceConnection: true,
      );

      expect(find.byType(PlaylistEditorPage), findsOneWidget);
      expect(find.text('Resonance'), findsOneWidget);
      expect(find.text('Midnight City'), findsOneWidget);
      expect(find.text('Strobe'), findsOneWidget);
      expect(find.text('Blinding Lights'), findsOneWidget);
      expect(find.text('Waiting to sync'), findsOneWidget);
      expect(find.textContaining('Added by'), findsWidgets);
      expect(
        find.text("You're offline · 1 change waiting to sync"),
        findsOneWidget,
      );
    },
  );
}
