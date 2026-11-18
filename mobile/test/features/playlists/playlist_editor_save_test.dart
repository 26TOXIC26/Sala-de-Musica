import 'package:app/core/clock/clock.dart';
import 'package:app/data/playlist_detail_controller.dart';
import 'package:app/features/playlists/editor_command_bar.dart';
import 'package:app/features/playlists/editor_conflict_card.dart';
import 'package:app/features/playlists/editor_track_row.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/editor_drag_helpers.dart';
import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The editor saves a move and tells the user when it cannot (mini phase 5.12): a conflict
// (somebody saved a move first) loads the list again and shows the card *Order Conflict
// Resolved*; any other problem puts the row back and shows a banner.

const _id = 'p-save';
final _now = DateTime.utc(2026, 10, 27, 12);

Map<String, Object?> _playlist({int songs = 4}) => samplePlaylist(
  id: _id,
  title: 'My Crate',
  creatorName: 'Maya',
  myRole: 'OWNER',
  tracks: [
    for (var i = 0; i < songs; i++)
      samplePlaylistTrack(
        id: 'row-$i',
        trackId: '${100 + i}',
        title: 'Song ${String.fromCharCode(65 + i)}',
        artist: 'Artist',
        position: (i + 1) * 1000.0,
      ),
  ],
);

Future<(FakeAuthBackend, ProviderContainer)> _open(
  WidgetTester tester, {
  int songs = 4,
  Size size = const Size(390, 1400),
  FakeAuthBackend? backend,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final fake = backend ?? FakeAuthBackend();
  fake
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken
    ..playlists = [_playlist(songs: songs)];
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

/// The backend breaks (a 500): a problem that is **not** the network. (A server that cannot be reached
/// is the offline mode now, which keeps the change on the phone: see `playlist_editor_offline_test.dart`.)
Future<ResponseBody> _serverFails(RequestOptions options) async =>
    jsonAnswer('{"detail":"The server broke."}', 500);

Rect _rect(WidgetTester tester, Finder finder) => tester.getRect(finder);

void main() {
  setUpAll(loadAppFonts);

  group('a conflict (409)', () {
    Future<FakeAuthBackend> conflict(WidgetTester tester) async {
      final (backend, _) = await _open(tester);
      // Somebody puts Song D first; this phone does not know yet.
      backend.anotherUserMoves(_id, 'row-3', 500.0);
      await dragRow(tester, 'Song A', 90);
      return backend;
    }

    testWidgets(
      'the list is the order of the other person, and the card shows',
      (tester) async {
        await conflict(tester);

        expect(rowTitles(tester), ['Song D', 'Song A', 'Song B', 'Song C']);
        expect(find.byType(EditorConflictCard), findsOneWidget);
        expect(find.text('Order Conflict Resolved'), findsOneWidget);
        expect(find.text('Just now'), findsOneWidget);
      },
    );

    testWidgets('the card is 16 under the last song and 24 over the buttons', (
      tester,
    ) async {
      await conflict(tester);

      final rows = find.byType(EditorTrackRow);
      final card = _rect(tester, find.byType(EditorConflictCard));
      expect(card.left, 20);
      expect(card.width, 350);
      expect(card.top, _rect(tester, rows.last).bottom + 16);
      expect(
        _rect(tester, find.byType(EditorCommandBar)).top,
        card.bottom + 24,
      );
    });

    testWidgets('there was no spinner and no banner: the page stayed', (
      tester,
    ) async {
      await conflict(tester);

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(AppBanner), findsNothing);
      expect(find.text('Try again'), findsNothing);
    });

    testWidgets('the list was asked for again, once', (tester) async {
      final backend = await conflict(tester);

      expect(backend.playlistDetailCalls, 2);
      expect(backend.reorders, hasLength(1));
    });

    testWidgets('Acknowledge takes the card away', (tester) async {
      await conflict(tester);
      final before = _rect(tester, find.byType(EditorCommandBar)).top;

      await tester.tap(find.text('Acknowledge'));
      await tester.pumpAndSettle();

      expect(find.byType(EditorConflictCard), findsNothing);
      expect(rowTitles(tester), ['Song D', 'Song A', 'Song B', 'Song C']);
      expect(
        _rect(tester, find.byType(EditorCommandBar)).top,
        lessThan(before),
      );
    });

    testWidgets(
      'the next drag is saved with the new version and the card stays',
      (tester) async {
        final backend = await conflict(tester);

        await dragRow(tester, 'Song D', 170);

        expect(backend.reorders.last['expected_version'], 2);
        expect(rowTitles(tester), ['Song A', 'Song B', 'Song D', 'Song C']);
        expect(find.byType(EditorConflictCard), findsOneWidget);
      },
    );

    testWidgets('the card has its words and the time of the clock', (
      tester,
    ) async {
      await conflict(tester);

      expect(find.text(EditorConflictCard.message), findsOneWidget);
      expect(find.text('Acknowledge'), findsOneWidget);
    });

    testWidgets('in a long list the card scrolls into view', (tester) async {
      final (backend, _) = await _open(
        tester,
        songs: 12,
        size: const Size(390, 700),
      );
      backend.anotherUserMoves(_id, 'row-11', 500.0);

      await dragRow(tester, 'Song A', 90);
      await tester.pump(const Duration(milliseconds: 400));

      final card = _rect(tester, find.byType(EditorConflictCard));
      expect(card.bottom, lessThanOrEqualTo(700));
      expect(card.top, greaterThanOrEqualTo(0));
    });
  });

  group('a problem that is not a conflict', () {
    Future<FakeAuthBackend> problem(WidgetTester tester) async {
      final backend = FakeAuthBackend()..reorderAnswer = _serverFails;
      await _open(tester, backend: backend);
      await dragRow(tester, 'Song A', 90);
      return backend;
    }

    testWidgets('the row goes back where it was', (tester) async {
      await problem(tester);

      expect(rowTitles(tester), ['Song A', 'Song B', 'Song C', 'Song D']);
    });

    testWidgets('a red banner with the sentence and Dismiss shows', (
      tester,
    ) async {
      await problem(tester);

      final banner = tester.widget<AppBanner>(find.byType(AppBanner));
      expect(banner.kind, AppBannerKind.error);
      expect(banner.message, contains('server'));
      expect(banner.linkLabel, 'Dismiss');
      expect(find.byType(EditorConflictCard), findsNothing);
    });

    testWidgets(
      'the banner is 16 under the last song and 24 over the buttons',
      (tester) async {
        await problem(tester);

        final rows = find.byType(EditorTrackRow);
        final banner = _rect(tester, find.byType(AppBanner));
        expect(banner.left, 20);
        expect(banner.width, 350);
        expect(banner.top, _rect(tester, rows.last).bottom + 16);
        expect(
          _rect(tester, find.byType(EditorCommandBar)).top,
          banner.bottom + 24,
        );
      },
    );

    testWidgets('Dismiss takes the banner away', (tester) async {
      await problem(tester);

      await tester.tap(find.text('Dismiss'));
      await tester.pumpAndSettle();

      expect(find.byType(AppBanner), findsNothing);
      expect(rowTitles(tester), ['Song A', 'Song B', 'Song C', 'Song D']);
    });

    testWidgets('a new drag takes the banner away at once', (tester) async {
      final backend = await problem(tester);
      backend.reorderAnswer = null;

      await dragRow(tester, 'Song A', 90);

      expect(find.byType(AppBanner), findsNothing);
      expect(rowTitles(tester), ['Song B', 'Song A', 'Song C', 'Song D']);
    });

    testWidgets('a 403 says the sentence of the backend', (tester) async {
      final backend = FakeAuthBackend();
      final (_, _) = await _open(tester, backend: backend);
      backend.playlists = [
        {..._playlist(), 'requires_license': true, 'my_role': 'VIEWER'},
      ];
      // The page still thinks the user can move (the role changed behind its back).
      await dragRow(tester, 'Song A', 90);

      expect(
        tester.widget<AppBanner>(find.byType(AppBanner)).message,
        'You do not have editor permissions for this licensed playlist.',
      );
      expect(rowTitles(tester), ['Song A', 'Song B', 'Song C', 'Song D']);
    });

    testWidgets('in a long list the banner scrolls into view', (tester) async {
      final backend = FakeAuthBackend()..reorderAnswer = _serverFails;
      await _open(
        tester,
        songs: 12,
        size: const Size(390, 700),
        backend: backend,
      );

      await dragRow(tester, 'Song A', 90);
      await tester.pump(const Duration(milliseconds: 400));

      final banner = _rect(tester, find.byType(AppBanner));
      expect(banner.bottom, lessThanOrEqualTo(700));
      expect(banner.top, greaterThanOrEqualTo(0));
    });
  });

  group('the page after a good save', () {
    testWidgets('has no card and no banner', (tester) async {
      await _open(tester);

      await dragRow(tester, 'Song A', 90);

      expect(find.byType(EditorConflictCard), findsNothing);
      expect(find.byType(AppBanner), findsNothing);
    });

    testWidgets('three drags in a row are saved one after the other', (
      tester,
    ) async {
      final (backend, container) = await _open(tester);

      await dragRow(tester, 'Song A', 90);
      await dragRow(tester, 'Song D', -170);
      await dragRow(tester, 'Song B', 90);

      expect(backend.reorders.map((b) => b['expected_version']), [1, 2, 3]);
      final playlist = container.read(playlistDetailProvider(_id)).value!;
      expect(playlist.playlist.version, 4);
      expect(rowTitles(tester), [
        for (final track in playlist.playlist.tracks) track.title,
      ]);
    });
  });
}
