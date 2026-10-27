import 'package:app/app/theme/app_shadows.dart';
import 'package:app/core/clock/clock.dart';
import 'package:app/data/playlist_detail_controller.dart';
import 'package:app/data/playlists_controller.dart';
import 'package:app/features/playlists/editor_track_row.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/editor_drag_helpers.dart';
import '../../helpers/events_card_helpers.dart';
import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The editor lets the user drag a song by its handle (mini phase 5.11): the row follows the
// finger, the others make room, and the list shows the new order at once. Nothing is sent to
// the backend yet (5.12 saves the order).

const _id = 'p-drag';
final _now = DateTime.utc(2026, 10, 27, 12);

List<Map<String, Object?>> _songs([int count = 4]) => [
  for (var i = 0; i < count; i++)
    samplePlaylistTrack(
      id: 'row-$i',
      trackId: '${100 + i}',
      title: 'Song ${String.fromCharCode(65 + i)}',
      artist: 'Artist ${String.fromCharCode(65 + i)}',
      position: (i + 1) * 1000.0,
    ),
];

Map<String, Object?> _playlist({
  String? role = 'OWNER',
  bool requiresLicense = false,
  int songs = 4,
}) => samplePlaylist(
  id: _id,
  title: 'My Crate',
  creatorName: 'Maya',
  myRole: role,
  requiresLicense: requiresLicense,
  tracks: _songs(songs),
);

Future<(FakeAuthBackend, ProviderContainer)> _open(
  WidgetTester tester, {
  Map<String, Object?>? playlist,
  Size size = const Size(390, 1400),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final fake = FakeAuthBackend()
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken
    ..playlists = [playlist ?? _playlist()];
  await pumpApp(
    tester,
    location: '/playlists/$_id',
    adapter: fake.adapter,
    settleTime: const Duration(milliseconds: 100),
    overrides: [clockProvider.overrideWithValue(() => _now)],
  );
  final container = ProviderScope.containerOf(
    tester.element(find.byType(EditorTrackRow).first),
  );
  return (fake, container);
}

void main() {
  setUpAll(loadAppFonts);

  group('dragging a song by its handle', () {
    testWidgets('one place down: the first song goes under the second', (
      tester,
    ) async {
      await _open(tester);

      await dragRow(tester, 'Song A', 90);

      expect(rowTitles(tester), ['Song B', 'Song A', 'Song C', 'Song D']);
    });

    testWidgets('one place up: the last song goes above the third', (
      tester,
    ) async {
      await _open(tester);

      await dragRow(tester, 'Song D', -90);

      expect(rowTitles(tester), ['Song A', 'Song B', 'Song D', 'Song C']);
    });

    testWidgets('to the end: the first song goes under the last', (
      tester,
    ) async {
      await _open(tester);

      await dragRow(tester, 'Song A', 320);

      expect(rowTitles(tester), ['Song B', 'Song C', 'Song D', 'Song A']);
    });

    testWidgets('to the top: the last song goes above the first', (
      tester,
    ) async {
      await _open(tester);

      await dragRow(tester, 'Song D', -300);

      expect(rowTitles(tester), ['Song D', 'Song A', 'Song B', 'Song C']);
    });

    testWidgets('two places, in the middle of the list', (tester) async {
      await _open(tester, playlist: _playlist(songs: 5));

      await dragRow(tester, 'Song B', 160);

      expect(rowTitles(tester), [
        'Song A',
        'Song C',
        'Song D',
        'Song B',
        'Song E',
      ]);
    });

    testWidgets('a tiny move leaves the song where it was', (tester) async {
      await _open(tester);

      await dragRow(tester, 'Song B', 10);

      expect(rowTitles(tester), ['Song A', 'Song B', 'Song C', 'Song D']);
    });

    testWidgets('two drags in a row', (tester) async {
      await _open(tester);

      await dragRow(tester, 'Song A', 90);
      await dragRow(tester, 'Song D', -170);

      expect(rowTitles(tester), ['Song B', 'Song D', 'Song A', 'Song C']);
    });

    testWidgets(
      'the rows are still 4 apart, and the buttons 24 under the last',
      (tester) async {
        await _open(tester);

        await dragRow(tester, 'Song A', 90);

        final rows = find.byType(EditorTrackRow);
        for (var i = 1; i < 4; i++) {
          expect(
            tester.getRect(rows.at(i)).top -
                tester.getRect(rows.at(i - 1)).bottom,
            4,
          );
        }
        expect(tester.getRect(rows.first).top, 296);
        expect(
          tester.getRect(find.text('Add Track')).top,
          greaterThan(tester.getRect(rows.last).bottom + 24),
        );
      },
    );

    testWidgets('the card, the count and the length do not change', (
      tester,
    ) async {
      await _open(tester);
      String line() => tester
          .widget<RichText>(
            find.textContaining('Curated by', findRichText: true),
          )
          .text
          .toPlainText();
      final before = line();

      await dragRow(tester, 'Song A', 90);

      expect(line(), before);
      expect(line(), 'Curated by Maya · 4 tracks · 16 min');
    });

    testWidgets(
      'the move is saved: one call with the song, its neighbours and the '
      'version',
      (tester) async {
        final (backend, _) = await _open(tester);

        await dragRow(tester, 'Song A', 90);

        expect(backend.reorders, [
          {
            'track_id': 'row-0',
            'prev_position': 2000.0,
            'next_position': 3000.0,
            'expected_version': 1,
          },
        ]);
      },
    );

    testWidgets('a tiny move sends nothing', (tester) async {
      final (backend, _) = await _open(tester);

      await dragRow(tester, 'Song B', 10);

      expect(backend.reorders, isEmpty);
    });

    testWidgets('after the answer the list keeps the new order and the new '
        'version', (tester) async {
      final (_, container) = await _open(tester);

      await dragRow(tester, 'Song A', 90);

      final playlist = container
          .read(playlistDetailProvider(_id))
          .value!
          .playlist;
      expect(playlist.version, 2);
      expect(playlist.tracks.map((t) => t.title), [
        'Song B',
        'Song A',
        'Song C',
        'Song D',
      ]);
      expect(rowTitles(tester), ['Song B', 'Song A', 'Song C', 'Song D']);
    });

    testWidgets('the row that is held is above the others and has a shadow', (
      tester,
    ) async {
      await _open(tester);
      final gesture = await tester.startGesture(
        tester.getCenter(gripOf('Song B')),
      );
      await tester.pump(const Duration(milliseconds: 50));
      await gesture.moveBy(const Offset(0, 30));
      await tester.pump(const Duration(milliseconds: 100));

      final lifted = find.ancestor(
        of: find.text('Song B'),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              widget.decoration is BoxDecoration &&
              listEquals(
                (widget.decoration as BoxDecoration).boxShadow,
                AppShadows.floating,
              ) &&
              (widget.decoration as BoxDecoration).borderRadius ==
                  BorderRadius.circular(12) &&
              (widget.decoration as BoxDecoration).color == null,
        ),
      );
      expect(lifted, findsOneWidget);
      // The lifted row brings its own Material (it is drawn over the page).
      expect(
        find.ancestor(of: find.text('Song B'), matching: find.byType(Material)),
        findsWidgets,
      );

      await gesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets(
      'the three dots of a moved row still open the sheet of that song',
      (tester) async {
        final handle = tester.ensureSemantics();
        await _open(tester);
        await dragRow(tester, 'Song A', 90);

        await tester.tap(find.bySemanticsLabel('More options for Song A'));
        await tester.pumpAndSettle();

        expect(find.text('Remove song'), findsOneWidget);
        handle.dispose();
      },
    );
  });

  group('the page scrolls by itself while a song is held at the edge', () {
    testWidgets('a long list: holding a song near the bottom scrolls down', (
      tester,
    ) async {
      await _open(
        tester,
        playlist: _playlist(songs: 12),
        size: const Size(390, 700),
      );
      ScrollPosition position() => tester
          .state<ScrollableState>(
            find.descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            ),
          )
          .position;
      expect(position().pixels, 0);

      final gesture = await tester.startGesture(
        tester.getCenter(gripOf('Song A')),
      );
      await tester.pump(const Duration(milliseconds: 50));
      await gesture.moveBy(const Offset(0, 250));
      await tester.pump(const Duration(milliseconds: 50));
      await gesture.moveBy(const Offset(0, 330));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }

      expect(position().pixels, greaterThan(100));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(rowTitles(tester).first, isNot('Song A'));
    });
  });

  group('who can drag', () {
    testWidgets('the owner has a handle on every row and the hint', (
      tester,
    ) async {
      await _open(tester);

      expect(iconNamed('grip_13.svg'), findsNWidgets(4));
      expect(find.byType(ReorderableDragStartListener), findsNWidgets(4));
      expect(find.byType(SliverReorderableList), findsOneWidget);
      expect(find.text('Press & drag handles to reorder'), findsOneWidget);
    });

    testWidgets('an editor of a playlist with the license can drag', (
      tester,
    ) async {
      await _open(
        tester,
        playlist: _playlist(role: 'EDITOR', requiresLicense: true),
      );

      await dragRow(tester, 'Song A', 90);

      expect(rowTitles(tester), ['Song B', 'Song A', 'Song C', 'Song D']);
    });

    testWidgets('a viewer of a playlist with no license can drag too', (
      tester,
    ) async {
      await _open(tester, playlist: _playlist(role: 'VIEWER'));

      await dragRow(tester, 'Song A', 90);

      expect(rowTitles(tester), ['Song B', 'Song A', 'Song C', 'Song D']);
    });

    testWidgets('a viewer of a playlist with the license has no handle and '
        'cannot drag', (tester) async {
      await _open(
        tester,
        playlist: _playlist(role: 'VIEWER', requiresLicense: true),
      );

      expect(iconNamed('grip_13.svg'), findsNothing);
      expect(find.byType(ReorderableDragStartListener), findsNothing);
      expect(find.byType(SliverReorderableList), findsNothing);
      expect(find.text('Press & drag handles to reorder'), findsNothing);
      expect(rowTitles(tester), ['Song A', 'Song B', 'Song C', 'Song D']);
      // The rows start 8 from the edge now, and they are still 4 apart.
      final rows = find.byType(EditorTrackRow);
      expect(tester.getRect(rows.first).left, 20);
      expect(
        tester.getRect(rows.at(1)).top - tester.getRect(rows.first).bottom,
        4,
      );
    });
  });

  group('a screen reader', () {
    /// The names of the actions that the row of [title] offers.
    List<String> actionsOf(WidgetTester tester, String title) {
      final node = tester.getSemantics(rowOf(title));
      final data = node.getSemanticsData();
      return [
        for (final id in data.customSemanticsActionIds ?? <int>[])
          CustomSemanticsAction.getAction(id)!.label ?? "",
      ];
    }

    testWidgets('can move a row: to the start, up, down and to the end', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _open(tester);

      final actions = actionsOf(tester, 'Song B');

      expect(
        actions,
        containsAll(['Move to the start', 'Move up', 'Move down']),
      );
      expect(actions, contains('Move to the end'));
      handle.dispose();
    });

    testWidgets('the first row cannot move up, and the last cannot move down', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _open(tester);

      final first = actionsOf(tester, 'Song A');
      final last = actionsOf(tester, 'Song D');

      expect(first, isNot(contains('Move up')));
      expect(first, isNot(contains('Move to the start')));
      expect(first, contains('Move down'));
      expect(last, isNot(contains('Move down')));
      expect(last, contains('Move up'));
      handle.dispose();
    });

    testWidgets('Move down changes the order', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester);
      final node = tester.getSemantics(rowOf('Song A'));
      final id = node.getSemanticsData().customSemanticsActionIds!.firstWhere(
        (id) => CustomSemanticsAction.getAction(id)!.label == 'Move down',
      );

      tester.semantics.performAction(
        find.semantics.byPredicate((candidate) => candidate.id == node.id),
        SemanticsAction.customAction,
        args: id,
      );
      await tester.pumpAndSettle();

      expect(rowTitles(tester), ['Song B', 'Song A', 'Song C', 'Song D']);
      handle.dispose();
    });

    testWidgets('a viewer of a playlist with the license is offered no move', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _open(
        tester,
        playlist: _playlist(role: 'VIEWER', requiresLicense: true),
      );

      final data = tester.getSemantics(rowOf('Song B')).getSemanticsData();

      expect(data.customSemanticsActionIds ?? <int>[], isEmpty);
      handle.dispose();
    });
  });

  group('the Library under the editor', () {
    testWidgets('gets the new order of the songs', (tester) async {
      final (_, container) = await _open(tester);
      await container.read(playlistsProvider.future);

      await dragRow(tester, 'Song A', 90);

      final library = container.read(playlistsProvider).value!;
      expect(library.single.tracks.map((t) => t.title), [
        'Song B',
        'Song A',
        'Song C',
        'Song D',
      ]);
      expect(
        container
            .read(playlistDetailProvider(_id))
            .value!
            .playlist
            .tracks
            .map((t) => t.title),
        ['Song B', 'Song A', 'Song C', 'Song D'],
      );
    });
  });
}
