import 'package:app/core/realtime/link_health.dart';
import 'package:app/data/pending_change.dart';
import 'package:app/data/pending_queue.dart';
import 'package:app/data/track.dart';
import 'package:app/shared/widgets/sync_problems_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/offline_world.dart';

// The card of the changes that the server refused (bonus VI.4, *Offline Mode*): the strip at the top
// of the app says that the connection is back, and this card says what the user must read.
//
// A widget test runs in fake time: everything that talks to the fake network is done inside
// `tester.runAsync` (real time), and the widgets are pumped outside of it.

PendingChange _change(String id, [String title = 'Blinding Lights']) =>
    PendingChange.add(
      id: id,
      playlistId: seedPlaylistId,
      playlistTitle: 'Late Night Coding Radio',
      track: Track(id: id, title: title, artist: 'The Weeknd'),
      createdAt: DateTime(2026, 11, 17),
    );

/// A world where [titles] wait to be sent, and the server refuses all of them (`403`).
Future<OfflineWorld> _worldWithRefusals(List<String> titles) async {
  final world = await startOfflineWorld();
  final queue = world.container.read(pendingQueueProvider.notifier);
  for (var i = 0; i < titles.length; i++) {
    await queue.add(_change('c$i', titles[i]));
  }
  world.backend.addPlaylistTrackAnswer = (options) async =>
      jsonAnswer('{"error":"No right to edit."}', 403);
  await world.sync.run(refresh: true);
  return world;
}

Future<void> _openLayer(WidgetTester tester, OfflineWorld world) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: world.container,
      child: const MaterialApp(
        home: SyncProblemsLayer(
          child: Scaffold(body: Center(child: Text('the page'))),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  setUpAll(loadAppFonts);

  group('the sentences', () {
    test('there is no card while all goes well', () async {
      final world = await startOfflineWorld();
      expect(world.container.read(syncProblemsProvider), isNull);
    });

    test(
      'there is no card after a synchronisation that took everything',
      () async {
        final world = await startOfflineWorld();
        await world.container
            .read(pendingQueueProvider.notifier)
            .add(_change('a'));

        await world.sync.run(refresh: true);

        expect(world.syncState.report!.clean, isTrue);
        expect(world.container.read(syncProblemsProvider), isNull);
      },
    );

    test('a change that the server refused is told, with its song and its playlist', () async {
      final world = await _worldWithRefusals(['Blinding Lights']);

      expect(world.container.read(syncProblemsProvider), [
        '1 change could not be applied',
        'Could not add “Blinding Lights” to “Late Night Coding Radio”: No right to edit.',
      ]);
    });

    test('says how many were synced when some were', () async {
      final world = await startOfflineWorld();
      final queue = world.container.read(pendingQueueProvider.notifier);
      await queue.add(_change('a', 'First'));
      await queue.add(_change('b', 'Second'));
      // The server takes the first song and refuses the second.
      world.backend.addPlaylistTrackAnswer = (options) async {
        final body = options.data as Map<String, Object?>;
        if (body['title'] == 'Second') {
          return jsonAnswer('{"error":"No right to edit."}', 403);
        }
        return jsonAnswer(
          '{"id":"row-1","track_id":"a","title":"First","artist":"The Weeknd",'
          '"album_art_url":null,"preview_audio_url":null,"duration_sec":0,'
          '"position":4000.0,"added_by":null,"added_by_name":null,'
          '"added_at":"2026-11-17T08:00:00Z"}',
          201,
        );
      };

      await world.sync.run(refresh: true);

      final lines = world.container.read(syncProblemsProvider)!;
      expect(lines.first, '1 change could not be applied (1 synced)');
      expect(lines[1], contains('“Second”'));
    });

    test('shows three sentences at most, and counts the others', () async {
      final world = await _worldWithRefusals(['A', 'B', 'C', 'D', 'E']);

      final lines = world.container.read(syncProblemsProvider)!;

      expect(lines.first, '5 changes could not be applied');
      expect(lines, hasLength(5));
      expect(lines.last, '+ 2 more');
    });
  });

  group('the layer', () {
    testWidgets('shows the card over the page, and a tap closes it', (
      tester,
    ) async {
      final world = (await tester.runAsync(
        () => _worldWithRefusals(['Blinding Lights']),
      ))!;
      await _openLayer(tester, world);

      expect(find.text('the page'), findsOneWidget);
      expect(find.text('1 change could not be applied'), findsOneWidget);
      expect(
        find.text(
          'Could not add “Blinding Lights” to “Late Night Coding Radio”: No right to edit.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('1 change could not be applied'));
      await tester.pump();

      expect(find.text('1 change could not be applied'), findsNothing);
      expect(world.syncState.report, isNull);
    });

    testWidgets('is not there when nothing was refused', (tester) async {
      final world = (await tester.runAsync(startOfflineWorld))!;
      await _openLayer(tester, world);

      expect(find.byType(SyncProblemsCard), findsNothing);
    });

    testWidgets(
      'goes under the Reconnecting pill when a live link is lost too',
      (tester) async {
        final world = (await tester.runAsync(
          () => _worldWithRefusals(['Blinding Lights']),
        ))!;
        await _openLayer(tester, world);
        final alone = tester.getTopLeft(find.byType(SyncProblemsCard)).dy;

        world.container.read(linkHealthProvider).report(Object(), lost: true);
        await tester.pump();
        await tester.pump();

        expect(tester.getTopLeft(find.byType(SyncProblemsCard)).dy, alone + 44);
      },
    );
  });

  testWidgets(
    'the card itself: the sentences, one under the other, and the tap',
    (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SyncProblemsCard(
                lines: const [
                  '2 changes could not be applied',
                  'First problem',
                  'Second problem',
                ],
                onTap: () => taps++,
              ),
            ),
          ),
        ),
      );

      expect(find.text('2 changes could not be applied'), findsOneWidget);
      expect(find.text('First problem'), findsOneWidget);
      expect(find.text('Second problem'), findsOneWidget);
      expect(
        tester.getSize(find.byType(SyncProblemsCard)).width,
        lessThanOrEqualTo(SyncProblemsCard.maxWidth),
      );
      await tester.tap(find.text('First problem'));
      expect(taps, 1);
    },
  );
}
