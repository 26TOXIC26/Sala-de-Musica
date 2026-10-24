import 'dart:async';
import 'dart:convert';

import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/core/api/api_client.dart';
import 'package:app/core/api/api_exception.dart';
import 'package:app/core/config/server_address_provider.dart';
import 'package:app/data/player_controller.dart';
import 'package:app/data/recent_searches.dart';
import 'package:app/data/token_store.dart';
import 'package:app/data/track.dart';
import 'package:app/features/search/track_row.dart';
import 'package:app/features/search/track_search_host.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/empty_state.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/fake_audio_engine.dart';
import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/memory_token_store.dart';
import '../../helpers/pump_app.dart';

// The live track search (mini phase 3.2): the box, the wait of 400 ms, the call, the
// 4 answers (the songs, no song, a problem, the wait), the recent searches and *Add*.

class _Page {
  _Page(this.backend, this.preferences, this.added, this.engine);

  final FakeAuthBackend backend;
  final SharedPreferences preferences;

  /// The fake audio engine (no sound).
  final FakeAudioEngine engine;

  /// The songs that `onAdd` received, in order.
  final List<Track> added;
}

Future<_Page> _open(
  WidgetTester tester, {
  FakeAuthBackend? backend,
  Map<String, Object> saved = const {},
  Future<AddOutcome> Function(Track track)? onAdd,
  Set<String> addedIds = const {},
  VoidCallback? onGoToQueue,
}) async {
  tester.view.physicalSize = const Size(390, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final fake =
      backend ??
      (FakeAuthBackend()
        ..validAccess = fakeLogin.accessToken
        ..validRefresh = fakeLogin.refreshToken);
  final preferences = await fakePreferences(saved);
  final added = <Track>[];
  final engine = FakeAudioEngine();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        clientInfoProvider.overrideWithValue(fakeClientInfo),
        httpClientAdapterProvider.overrideWithValue(fake.adapter),
        tokenStoreProvider.overrideWithValue(MemoryTokenStore(fakeLogin)),
        audioEngineProvider.overrideWithValue(engine),
      ],
      child: MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TrackSearchHost(
              targetName: 'Sunday Rooftop Session',
              addedIds: addedIds,
              onGoToQueue: onGoToQueue,
              onAdd: (track) {
                added.add(track);
                return onAdd == null
                    ? Future.value(AddOutcome.added)
                    : onAdd(track);
              },
            ),
          ),
        ),
      ),
    ),
  );
  // The saved login is read at the start: wait for it.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  return _Page(fake, preferences, added, engine);
}

/// Types in the box, then waits for the 400 ms and for the answer.
Future<void> _type(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.pump(const Duration(milliseconds: 450));
  await tester.pump(const Duration(milliseconds: 50));
}

/// Lets the call and its answer go through (the request reaches the fake network a
/// few milliseconds after the tap).
Future<void> _later(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 50));
}

Future<ResponseBody> _serverIsOff(RequestOptions options) async {
  throw DioException.connectionError(
    requestOptions: options,
    reason: 'The server is off (a fake, for the test).',
  );
}

Finder get _rows => find.byType(TrackRow);

void main() {
  setUpAll(loadAppFonts);

  group('the start', () {
    testWidgets('nothing is searched, and the recent searches that were saved '
        'show as chips', (tester) async {
      final page = await _open(
        tester,
        saved: {
          recentSearchesKey: ['Daft Punk', 'M83'],
        },
      );
      await tester.pump(const Duration(seconds: 2));

      expect(find.text('RECENT'), findsOneWidget);
      expect(find.text('Daft Punk'), findsOneWidget);
      expect(find.text('M83'), findsOneWidget);
      expect(page.backend.musicSearches, isEmpty);
    });

    testWidgets('no saved search: no RECENT', (tester) async {
      await _open(tester);

      expect(find.text('RECENT'), findsNothing);
      expect(find.text('Try an artist or a song name.'), findsOneWidget);
    });

    testWidgets('the line Adding to has the name that the page gave', (
      tester,
    ) async {
      await _open(tester);

      expect(find.text('Adding to: Sunday Rooftop Session'), findsOneWidget);
    });
  });

  group('the wait of 400 ms', () {
    testWidgets('nothing is searched before the user stops typing for 400 ms', (
      tester,
    ) async {
      final page = await _open(tester);

      await tester.enterText(find.byType(TextField), 'daft');
      await tester.pump(const Duration(milliseconds: 399));
      expect(page.backend.musicSearches, isEmpty);

      await tester.pump(const Duration(milliseconds: 2));
      await _later(tester);
      expect(page.backend.musicSearches, ['q=daft limit=20']);
    });

    testWidgets('typing again restarts the wait: only the last text is '
        'searched', (tester) async {
      final page = await _open(tester);

      await tester.enterText(find.byType(TextField), 'd');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.enterText(find.byType(TextField), 'da');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.enterText(find.byType(TextField), 'daft');
      await tester.pump(const Duration(milliseconds: 450));

      expect(page.backend.musicSearches, ['q=daft limit=20']);
    });

    testWidgets('the spaces around the text are cut', (tester) async {
      final page = await _open(tester);

      await _type(tester, '  daft  ');

      expect(page.backend.musicSearches, ['q=daft limit=20']);
    });

    testWidgets('only spaces: nothing is searched, and it is the start', (
      tester,
    ) async {
      final page = await _open(tester);

      await _type(tester, '    ');

      expect(page.backend.musicSearches, isEmpty);
      expect(find.text('Try an artist or a song name.'), findsOneWidget);
    });

    testWidgets(
      'the search key searches at once, and the wait that was running '
      'does not search a second time',
      (tester) async {
        final page = await _open(tester);

        await tester.enterText(find.byType(TextField), 'daft');
        await tester.testTextInput.receiveAction(TextInputAction.search);
        await _later(tester);
        expect(page.backend.musicSearches, ['q=daft limit=20']);

        await tester.pump(const Duration(seconds: 1));
        expect(page.backend.musicSearches, ['q=daft limit=20']);
      },
    );

    testWidgets('the search key with an empty box does nothing', (
      tester,
    ) async {
      final page = await _open(tester);

      await tester.tap(find.byType(TextField));
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pump();

      expect(page.backend.musicSearches, isEmpty);
    });

    testWidgets('the debounce can be changed', (tester) async {
      // (The default 400 ms is tested above: here only that the parameter is used.)
      final backend = FakeAuthBackend()
        ..validAccess = fakeLogin.accessToken
        ..validRefresh = fakeLogin.refreshToken;
      final preferences = await fakePreferences();
      tester.view.physicalSize = const Size(390, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(preferences),
            clientInfoProvider.overrideWithValue(fakeClientInfo),
            httpClientAdapterProvider.overrideWithValue(backend.adapter),
            tokenStoreProvider.overrideWithValue(MemoryTokenStore(fakeLogin)),
            audioEngineProvider.overrideWithValue(FakeAudioEngine()),
          ],
          child: MaterialApp(
            theme: AppTheme.dark,
            home: Scaffold(
              body: SingleChildScrollView(
                child: TrackSearchHost(
                  targetName: 'x',
                  debounce: const Duration(milliseconds: 100),
                  onAdd: (track) async => AddOutcome.added,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));

      await tester.enterText(find.byType(TextField), 'daft');
      await tester.pump(const Duration(milliseconds: 120));
      await _later(tester);

      expect(backend.musicSearches, ['q=daft limit=20']);
    });
  });

  group('the answer', () {
    testWidgets('while the call runs: a cyan spinner "Searching", and no old '
        'songs', (tester) async {
      final answer = Completer<ResponseBody>();
      final backend = FakeAuthBackend()
        ..validAccess = fakeLogin.accessToken
        ..validRefresh = fakeLogin.refreshToken
        ..musicAnswer = (options) => answer.future;
      await _open(tester, backend: backend);

      await _type(tester, 'daft');

      final spinner = tester.widget<CircularProgressIndicator>(
        find.byType(CircularProgressIndicator),
      );
      expect(spinner.color, AppColors.accentCyan);
      expect(spinner.semanticsLabel, 'Searching');
      expect(_rows, findsNothing);

      answer.complete(
        jsonAnswer(jsonEncode(sampleTrackRows().take(1).toList()), 200),
      );
      await _later(tester);

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(_rows, findsOneWidget);
    });

    testWidgets(
      'the songs: a row for each, with the title, the artist and album, '
      'and the length',
      (tester) async {
        await _open(tester);

        await _type(tester, 'daft punk');

        expect(_rows, findsNWidgets(3));
        expect(find.text('Get Lucky'), findsOneWidget);
        expect(find.text('Daft Punk · Random Access Memories'), findsOneWidget);
        expect(find.text('6:09'), findsOneWidget);
        expect(find.text('One More Time'), findsOneWidget);
        expect(find.text('5:20'), findsOneWidget);
        expect(find.text('Previews are 30 seconds long.'), findsOneWidget);
      },
    );

    testWidgets('the songs keep the order of the backend', (tester) async {
      await _open(tester);

      await _type(tester, 'daft punk');

      final titles = [
        for (final row in tester.widgetList<TrackRow>(_rows)) row.track.title,
      ];
      expect(titles, ['Get Lucky', 'One More Time', 'Digital Love']);
    });

    testWidgets('no song: No songs found for “...” with the text that was '
        'searched', (tester) async {
      await _open(tester);

      await _type(tester, '  qqqq  ');

      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text('No songs found for “qqqq”.'), findsOneWidget);
      expect(find.text('Try another name.'), findsOneWidget);
    });

    testWidgets('a problem: the banner with the sentence of the app and Try '
        'again', (tester) async {
      final backend = FakeAuthBackend()
        ..validAccess = fakeLogin.accessToken
        ..validRefresh = fakeLogin.refreshToken
        ..musicAnswer = _serverIsOff;
      await _open(tester, backend: backend);

      await _type(tester, 'daft');

      final banner = tester.widget<AppBanner>(find.byType(AppBanner));
      expect(banner.kind, AppBannerKind.error);
      expect(
        banner.message,
        "Can't reach the server. Check your connection and the server address.",
      );
      expect(banner.linkLabel, 'Try again');
      expect(_rows, findsNothing);
    });

    testWidgets('Try again searches the same text again, and shows the songs', (
      tester,
    ) async {
      final backend = FakeAuthBackend()
        ..validAccess = fakeLogin.accessToken
        ..validRefresh = fakeLogin.refreshToken
        ..musicAnswer = _serverIsOff;
      await _open(tester, backend: backend);
      await _type(tester, 'daft');
      backend.musicAnswer = null;

      await tester.tap(find.text('Try again'));
      await _later(tester);

      expect(backend.musicSearches, ['q=daft limit=20', 'q=daft limit=20']);
      expect(find.byType(AppBanner), findsNothing);
      expect(_rows, findsWidgets);
    });

    testWidgets('Try again searches the text that failed, even when the user '
        'typed something else a moment ago', (tester) async {
      final backend = FakeAuthBackend()
        ..validAccess = fakeLogin.accessToken
        ..validRefresh = fakeLogin.refreshToken
        ..musicAnswer = _serverIsOff;
      await _open(tester, backend: backend);
      await _type(tester, 'daft');
      backend.musicAnswer = null;

      // The user types more, and taps Try again before the 400 ms are over.
      await tester.enterText(find.byType(TextField), '  tame impala ');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Try again'));
      await _later(tester);

      expect(backend.musicSearches[1], 'q=daft limit=20');
    });

    testWidgets('a new search after a problem replaces the banner', (
      tester,
    ) async {
      final backend = FakeAuthBackend()
        ..validAccess = fakeLogin.accessToken
        ..validRefresh = fakeLogin.refreshToken
        ..musicAnswer = _serverIsOff;
      await _open(tester, backend: backend);
      await _type(tester, 'daft');
      backend.musicAnswer = null;

      await _type(tester, 'tame');

      expect(find.byType(AppBanner), findsNothing);
      expect(find.text('Let It Happen'), findsOneWidget);
    });

    testWidgets('a crash of the backend (500) is told with the sentence of '
        'the app, not the HTML', (tester) async {
      final backend = FakeAuthBackend()
        ..validAccess = fakeLogin.accessToken
        ..validRefresh = fakeLogin.refreshToken
        ..musicAnswer = (options) async => ResponseBody.fromString(
          '<html>Server Error</html>',
          500,
          headers: {
            Headers.contentTypeHeader: ['text/html'],
          },
        );
      await _open(tester, backend: backend);

      await _type(tester, 'daft');

      final banner = tester.widget<AppBanner>(find.byType(AppBanner));
      expect(banner.message, isNot(contains('<html>')));
      expect(banner.message, isNotEmpty);
    });
  });

  group('an older search is never shown after a newer one', () {
    testWidgets('the slow answer of "da" comes after the answer of "tame": it '
        'is dropped', (tester) async {
      final slow = Completer<ResponseBody>();
      final backend = FakeAuthBackend()
        ..validAccess = fakeLogin.accessToken
        ..validRefresh = fakeLogin.refreshToken;
      backend.musicAnswer = (options) {
        if (options.queryParameters['q'] == 'da') return slow.future;
        // The others answer like the real fake: look in the list.
        return Future.value(
          jsonAnswer(jsonEncode([sampleTrackRows().last]), 200),
        );
      };
      await _open(tester, backend: backend);

      await _type(tester, 'da');
      await _type(tester, 'tame');
      expect(find.text('Let It Happen'), findsOneWidget);

      slow.complete(
        jsonAnswer(jsonEncode(sampleTrackRows().take(3).toList()), 200),
      );
      await tester.pumpAndSettle();

      expect(find.text('Let It Happen'), findsOneWidget);
      expect(find.text('Get Lucky'), findsNothing);
    });

    testWidgets('a late problem of an older search is dropped too', (
      tester,
    ) async {
      final slow = Completer<ResponseBody>();
      final backend = FakeAuthBackend()
        ..validAccess = fakeLogin.accessToken
        ..validRefresh = fakeLogin.refreshToken;
      backend.musicAnswer = (options) {
        if (options.queryParameters['q'] == 'da') return slow.future;
        return Future.value(
          jsonAnswer(jsonEncode([sampleTrackRows().last]), 200),
        );
      };
      await _open(tester, backend: backend);
      await _type(tester, 'da');
      await _type(tester, 'tame');

      slow.completeError(
        DioException.connectionError(
          requestOptions: RequestOptions(path: 'music/search/'),
          reason: 'late',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AppBanner), findsNothing);
      expect(find.text('Let It Happen'), findsOneWidget);
    });

    testWidgets('the x empties the box: the answer that is still on its way is '
        'dropped, and it is the start', (tester) async {
      final slow = Completer<ResponseBody>();
      final backend = FakeAuthBackend()
        ..validAccess = fakeLogin.accessToken
        ..validRefresh = fakeLogin.refreshToken
        ..musicAnswer = (options) => slow.future;
      await _open(tester, backend: backend);
      await _type(tester, 'daft');
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Clear'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Try an artist or a song name.'), findsOneWidget);

      slow.complete(jsonAnswer(jsonEncode(sampleTrackRows()), 200));
      await tester.pumpAndSettle();

      expect(_rows, findsNothing);
      expect(find.text('Try an artist or a song name.'), findsOneWidget);
    });

    testWidgets('typing nothing after the songs shows the start again', (
      tester,
    ) async {
      await _open(tester);
      await _type(tester, 'daft');
      expect(_rows, findsWidgets);

      await tester.enterText(find.byType(TextField), '');
      await tester.pump();

      expect(_rows, findsNothing);
      expect(find.text('Try an artist or a song name.'), findsOneWidget);
    });

    testWidgets('leaving the sheet while the wait runs: no search, no error', (
      tester,
    ) async {
      final page = await _open(tester);
      await tester.enterText(find.byType(TextField), 'daft');
      await tester.pump(const Duration(milliseconds: 100));

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));

      expect(page.backend.musicSearches, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('leaving the sheet while the answer is on its way: no error', (
      tester,
    ) async {
      final slow = Completer<ResponseBody>();
      final backend = FakeAuthBackend()
        ..validAccess = fakeLogin.accessToken
        ..validRefresh = fakeLogin.refreshToken
        ..musicAnswer = (options) => slow.future;
      await _open(tester, backend: backend);
      await _type(tester, 'daft');

      await tester.pumpWidget(const SizedBox());
      slow.complete(jsonAnswer(jsonEncode(sampleTrackRows()), 200));
      await _later(tester);

      expect(tester.takeException(), isNull);
    });
  });

  group('the recent searches', () {
    testWidgets('a search that found songs is saved, and shows in the start', (
      tester,
    ) async {
      final page = await _open(tester);

      await _type(tester, 'daft punk');

      expect(page.preferences.getStringList(recentSearchesKey), ['daft punk']);
      await tester.tap(find.bySemanticsLabel('Clear'));
      await tester.pump();
      expect(find.text('RECENT'), findsOneWidget);
      expect(find.text('daft punk'), findsOneWidget);
    });

    testWidgets('a search with no song is not saved', (tester) async {
      final page = await _open(tester);

      await _type(tester, 'qqqq');

      expect(page.preferences.getStringList(recentSearchesKey), isNull);
    });

    testWidgets('a search that fails is not saved', (tester) async {
      final backend = FakeAuthBackend()
        ..validAccess = fakeLogin.accessToken
        ..validRefresh = fakeLogin.refreshToken
        ..musicAnswer = _serverIsOff;
      final page = await _open(tester, backend: backend);

      await _type(tester, 'daft');

      expect(page.preferences.getStringList(recentSearchesKey), isNull);
    });

    testWidgets('the same text again goes first and is there once', (
      tester,
    ) async {
      final page = await _open(
        tester,
        saved: {
          recentSearchesKey: ['M83', 'tame'],
        },
      );

      await _type(tester, 'Tame');

      expect(page.preferences.getStringList(recentSearchesKey), [
        'Tame',
        'M83',
      ]);
    });

    testWidgets('a tap on a chip puts its text in the box and searches at '
        'once (no wait)', (tester) async {
      final page = await _open(
        tester,
        saved: {
          recentSearchesKey: ['Daft Punk', 'M83'],
        },
      );

      await tester.tap(find.text('Daft Punk'));
      await _later(tester);

      expect(page.backend.musicSearches, ['q=Daft Punk limit=20']);
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        'Daft Punk',
      );
      await tester.pump(const Duration(seconds: 1));
      expect(page.backend.musicSearches, hasLength(1));
      expect(_rows, findsWidgets);
    });

    testWidgets('a chip whose search finds nothing shows No songs found', (
      tester,
    ) async {
      await _open(
        tester,
        saved: {
          recentSearchesKey: ['M83'],
        },
      );

      await tester.tap(find.text('M83'));
      await _later(tester);

      expect(find.text('No songs found for “M83”.'), findsOneWidget);
    });
  });

  group('Add', () {
    testWidgets(
      'calls onAdd with the song of the row, and the row says Added',
      (tester) async {
        final page = await _open(tester);
        await _type(tester, 'daft punk');

        await tester.tap(find.text('Add').at(1));
        await tester.pump();
        await tester.pump();

        expect(page.added.map((track) => track.id), ['2']);
        expect(find.text('Added'), findsOneWidget);
        expect(find.text('Add'), findsNWidgets(2));
      },
    );

    testWidgets('the songs that were in the queue before say Added at once', (
      tester,
    ) async {
      await _open(tester, addedIds: {'1', '3'});
      await _type(tester, 'daft punk');

      expect(find.text('Added'), findsNWidgets(2));
      expect(find.text('Add'), findsOneWidget);
    });

    testWidgets('the button is pale while the backend answers, and a second '
        'tap does nothing', (tester) async {
      final answer = Completer<AddOutcome>();
      final page = await _open(tester, onAdd: (track) => answer.future);
      await _type(tester, 'daft punk');

      await tester.tap(find.text('Add').first);
      await tester.pump();

      final row = tester.widget<TrackRow>(_rows.first);
      expect(row.isAdding, isTrue);
      await tester.tap(find.text('Add').first, warnIfMissed: false);
      await tester.pump();
      expect(page.added, hasLength(1));

      answer.complete(AddOutcome.added);
      await _later(tester);
      expect(tester.widget<TrackRow>(_rows.first).isAdding, isFalse);
      expect(tester.widget<TrackRow>(_rows.first).isAdded, isTrue);
    });

    testWidgets('a song that is Added cannot be added again, even when the '
        'row is asked twice', (tester) async {
      final page = await _open(tester, addedIds: {'1'});
      await _type(tester, 'daft punk');

      final row = tester.widget<TrackRow>(_rows.first);
      expect(row.isAdded, isTrue);
      row.onAdd!();
      await _later(tester);

      expect(page.added, isEmpty);
    });

    testWidgets('two calls of Add for the same song before the answer send '
        'only one', (tester) async {
      final answer = Completer<AddOutcome>();
      final page = await _open(tester, onAdd: (track) => answer.future);
      await _type(tester, 'daft punk');

      final add = tester.widget<TrackRow>(_rows.first).onAdd!;
      add();
      add();
      await tester.pump();

      expect(page.added, hasLength(1));
      answer.complete(AddOutcome.added);
      await _later(tester);
    });

    testWidgets('a good answer (added) shows no banner', (tester) async {
      await _open(tester);
      await _type(tester, 'daft punk');

      await tester.tap(find.text('Add').first);
      await _later(tester);

      expect(find.byType(AppBanner), findsNothing);
      expect(find.text('Added'), findsOneWidget);
    });

    testWidgets(
      'a good answer that comes after the sheet is closed: no error',
      (tester) async {
        final answer = Completer<AddOutcome>();
        await _open(tester, onAdd: (track) => answer.future);
        await _type(tester, 'daft punk');
        await tester.tap(find.text('Add').first);
        await tester.pump();

        await tester.pumpWidget(const SizedBox());
        answer.complete(AddOutcome.added);
        await _later(tester);

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('alreadyQueued: the banner shows, and the song says Added', (
      tester,
    ) async {
      await _open(
        tester,
        onAdd: (track) async => AddOutcome.alreadyQueued,
        onGoToQueue: () {},
      );
      await _type(tester, 'daft punk');

      await tester.tap(find.text('Add').first);
      await _later(tester);

      final banner = tester.widget<AppBanner>(find.byType(AppBanner));
      expect(banner.kind, AppBannerKind.warning);
      expect(
        banner.message,
        'This track is already in the queue. You can upvote it instead.',
      );
      expect(find.text('Added'), findsOneWidget);
    });

    testWidgets(
      'the link Go to the queue hides the banner and calls the page',
      (tester) async {
        var links = 0;
        await _open(
          tester,
          onAdd: (track) async => AddOutcome.alreadyQueued,
          onGoToQueue: () => links++,
        );
        await _type(tester, 'daft punk');
        await tester.tap(find.text('Add').first);
        await tester.pump();
        await tester.pump();

        await tester.tap(find.text('Go to the queue'));
        await tester.pump();

        expect(links, 1);
        expect(find.byType(AppBanner), findsNothing);
      },
    );

    testWidgets('without onGoToQueue the banner has no link', (tester) async {
      await _open(tester, onAdd: (track) async => AddOutcome.alreadyQueued);
      await _type(tester, 'daft punk');

      await tester.tap(find.text('Add').first);
      await _later(tester);

      expect(find.byType(AppBanner), findsOneWidget);
      expect(find.text('Go to the queue'), findsNothing);
    });

    testWidgets('typing again hides the banner', (tester) async {
      await _open(tester, onAdd: (track) async => AddOutcome.alreadyQueued);
      await _type(tester, 'daft punk');
      await tester.tap(find.text('Add').first);
      await _later(tester);
      expect(find.byType(AppBanner), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'daft pun');
      await tester.pump();

      expect(find.byType(AppBanner), findsNothing);
    });

    testWidgets('a problem of the backend: a red banner in the sheet with its '
        'sentence (not a snack bar: it would be hidden), and the button is '
        'back', (tester) async {
      await _open(
        tester,
        onAdd: (track) async => throw const ApiException(
          kind: ApiErrorKind.forbidden,
          message: 'You are outside the event perimeter.',
        ),
      );
      await _type(tester, 'daft punk');

      await tester.tap(find.text('Add').first);
      await _later(tester);

      final banner = tester.widget<AppBanner>(find.byType(AppBanner));
      expect(banner.kind, AppBannerKind.error);
      expect(banner.message, 'You are outside the event perimeter.');
      expect(find.byType(SnackBar), findsNothing);
      expect(find.text('Add'), findsNWidgets(3));
      expect(find.text('Added'), findsNothing);
      expect(tester.widget<TrackRow>(_rows.first).isAdding, isFalse);
    });

    testWidgets('the banner of a problem goes when the user types again', (
      tester,
    ) async {
      await _open(
        tester,
        onAdd: (track) async => throw const ApiException(
          kind: ApiErrorKind.server,
          message: 'The server had a problem.',
        ),
      );
      await _type(tester, 'daft punk');
      await tester.tap(find.text('Add').first);
      await _later(tester);
      expect(find.byType(AppBanner), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'daft pun');
      await tester.pump();

      expect(find.byType(AppBanner), findsNothing);
    });

    testWidgets('the banner of a problem goes when the user tries Add again', (
      tester,
    ) async {
      var fail = true;
      await _open(
        tester,
        onAdd: (track) async {
          if (fail) {
            throw const ApiException(
              kind: ApiErrorKind.server,
              message: 'The server had a problem.',
            );
          }
          return AddOutcome.added;
        },
      );
      await _type(tester, 'daft punk');
      await tester.tap(find.text('Add').first);
      await _later(tester);
      expect(find.byType(AppBanner), findsOneWidget);
      fail = false;

      await tester.tap(find.text('Add').first);
      await _later(tester);

      expect(find.byType(AppBanner), findsNothing);
      expect(find.text('Added'), findsOneWidget);
    });

    testWidgets('an answer that comes after the sheet is closed: no error', (
      tester,
    ) async {
      final answer = Completer<AddOutcome>();
      await _open(tester, onAdd: (track) => answer.future);
      await _type(tester, 'daft punk');
      await tester.tap(find.text('Add').first);
      await tester.pump();

      await tester.pumpWidget(const SizedBox());
      answer.completeError(Exception('late'));
      await tester.pump();

      expect(tester.takeException(), isNull);
    });
  });

  group('the play button (3.3)', () {
    testWidgets('a tap loads the preview of the song, and the button says it '
        'plays: a pause icon', (tester) async {
      final handle = tester.ensureSemantics();
      final page = await _open(tester);
      await _type(tester, 'daft punk');

      await tester.tap(find.bySemanticsLabel('Play preview of Get Lucky'));
      await _later(tester);

      expect(page.engine.loads, [
        'https://cdnt-preview.example.com/preview.mp3',
      ]);
      expect(page.engine.isPlaying, isTrue);
      final row = tester.widget<TrackRow>(_rows.first);
      expect(row.isPlaying, isTrue);
      expect(row.isPreparing, isFalse);
      expect(
        find.bySemanticsLabel('Pause preview of Get Lucky'),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('while the preview is fetched the button is a small spinner', (
      tester,
    ) async {
      final page = await _open(tester);
      page.engine.loadGate = Completer<void>();
      await _type(tester, 'daft punk');

      await tester.tap(find.bySemanticsLabel('Play preview of Get Lucky'));
      await tester.pump();

      final row = tester.widget<TrackRow>(_rows.first);
      expect(row.isPreparing, isTrue);
      expect(row.isPlaying, isFalse);
      page.engine.loadGate!.complete();
      await _later(tester);
      expect(tester.widget<TrackRow>(_rows.first).isPlaying, isTrue);
    });

    testWidgets('a tap on the same song pauses it, and the icon is a '
        'triangle again', (tester) async {
      final page = await _open(tester);
      await _type(tester, 'daft punk');
      await tester.tap(find.bySemanticsLabel('Play preview of Get Lucky'));
      await _later(tester);

      await tester.tap(find.bySemanticsLabel('Pause preview of Get Lucky'));
      await _later(tester);

      expect(page.engine.pauses, 1);
      expect(tester.widget<TrackRow>(_rows.first).isPlaying, isFalse);
      expect(
        find.bySemanticsLabel('Play preview of Get Lucky'),
        findsOneWidget,
      );
    });

    testWidgets('a tap on another song switches: only one row plays', (
      tester,
    ) async {
      final page = await _open(tester);
      await _type(tester, 'daft punk');
      await tester.tap(find.bySemanticsLabel('Play preview of Get Lucky'));
      await _later(tester);

      await tester.tap(find.bySemanticsLabel('Play preview of One More Time'));
      await _later(tester);

      expect(page.engine.loads, hasLength(2));
      final playing = [
        for (final row in tester.widgetList<TrackRow>(_rows))
          if (row.isPlaying) row.track.title,
      ];
      expect(playing, ['One More Time']);
    });

    testWidgets('a song with no preview has a pale play button that does '
        'nothing', (tester) async {
      final page = await _open(tester);
      await _type(tester, 'daft punk');

      final row = tester
          .widgetList<TrackRow>(_rows)
          .firstWhere((row) => row.track.title == 'Digital Love');
      expect(row.onPlay, isNull);
      await tester.tap(
        find.bySemanticsLabel('Play preview of Digital Love'),
        warnIfMissed: false,
      );
      await _later(tester);

      expect(page.engine.loads, isEmpty);
    });

    testWidgets(
      'a preview that cannot be played: a red banner in the sheet with '
      'the sentence, and the button is a triangle again',
      (tester) async {
        final page = await _open(tester);
        page.engine.loadError = Exception('404');
        await _type(tester, 'daft punk');

        await tester.tap(find.bySemanticsLabel('Play preview of Get Lucky'));
        await _later(tester);

        final banner = tester.widget<AppBanner>(find.byType(AppBanner));
        expect(banner.kind, AppBannerKind.error);
        expect(banner.message, 'This preview cannot be played right now.');
        expect(find.byType(SnackBar), findsNothing);
        expect(tester.widget<TrackRow>(_rows.first).isPlaying, isFalse);
        expect(tester.widget<TrackRow>(_rows.first).isPreparing, isFalse);
      },
    );

    testWidgets('the banner of a preview goes when the next preview starts', (
      tester,
    ) async {
      final page = await _open(tester);
      page.engine.loadError = Exception('404');
      await _type(tester, 'daft punk');
      await tester.tap(find.bySemanticsLabel('Play preview of Get Lucky'));
      await _later(tester);
      expect(find.byType(AppBanner), findsOneWidget);
      page.engine.loadError = null;

      await tester.tap(find.bySemanticsLabel('Play preview of One More Time'));
      await _later(tester);

      expect(find.byType(AppBanner), findsNothing);
      expect(tester.widget<TrackRow>(_rows.at(1)).isPlaying, isTrue);
    });

    testWidgets('the same problem twice is told twice', (tester) async {
      final page = await _open(tester);
      page.engine.loadError = Exception('404');
      await _type(tester, 'daft punk');
      await tester.tap(find.bySemanticsLabel('Play preview of Get Lucky'));
      await _later(tester);
      await tester.enterText(find.byType(TextField), 'daft punk ');
      await tester.pump();
      expect(find.byType(AppBanner), findsNothing);

      await tester.tap(find.bySemanticsLabel('Play preview of Get Lucky'));
      await _later(tester);

      expect(find.byType(AppBanner), findsOneWidget);
    });

    testWidgets('the preview goes on when the sheet is closed', (tester) async {
      final page = await _open(tester);
      await _type(tester, 'daft punk');
      await tester.tap(find.bySemanticsLabel('Play preview of Get Lucky'));
      await _later(tester);

      await tester.pumpWidget(const SizedBox());

      expect(page.engine.isPlaying, isTrue);
      expect(page.engine.stops, 0);
    });

    testWidgets('Add keeps working while a preview plays', (tester) async {
      final page = await _open(tester);
      await _type(tester, 'daft punk');
      await tester.tap(find.bySemanticsLabel('Play preview of Get Lucky'));
      await _later(tester);

      await tester.tap(find.text('Add').at(1));
      await _later(tester);

      expect(page.added.map((track) => track.title), ['One More Time']);
      expect(page.engine.isPlaying, isTrue);
    });
  });
}
