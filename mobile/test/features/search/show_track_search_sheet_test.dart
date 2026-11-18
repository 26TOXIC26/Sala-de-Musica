import 'package:app/app/theme/app_theme.dart';
import 'package:app/core/api/api_client.dart';
import 'package:app/core/config/server_address_provider.dart';
import 'package:app/data/player_controller.dart';
import 'package:app/data/token_store.dart';
import 'package:app/data/track.dart';
import 'package:app/features/search/track_row.dart';
import 'package:app/features/search/track_search_host.dart';
import 'package:app/features/search/track_search_sheet.dart';
import 'package:app/shared/widgets/app_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_audio_engine.dart';
import '../../helpers/fake_auth_backend.dart';
import '../../helpers/fake_my_profile.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/memory_token_store.dart';
import '../../helpers/pump_app.dart';

// showTrackSearchSheet (mini phase 3.2): what a page gives to the live search when it
// opens it: the name of the target, the songs that are there, what *Add* does and
// what the link of the banner does.

Future<FakeAuthBackend> _open(
  WidgetTester tester, {
  Set<String> addedIds = const {},
  Future<AddOutcome> Function(Track track)? onAdd,
  VoidCallback? onGoToQueue,
  List<Map<String, Object?>>? tracks,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final backend = FakeAuthBackend()
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken;
  if (tracks != null) backend.tracks = tracks;
  final preferences = await fakePreferences();
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => showTrackSearchSheet(
                context,
                targetName: 'My playlist',
                addedIds: addedIds,
                onAdd: onAdd ?? (track) async => AddOutcome.added,
                onGoToQueue: onGoToQueue,
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const Scaffold(body: Text('Profile page')),
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        clientInfoProvider.overrideWithValue(fakeClientInfo),
        httpClientAdapterProvider.overrideWithValue(backend.adapter),
        tokenStoreProvider.overrideWithValue(MemoryTokenStore(fakeLogin)),
        audioEngineProvider.overrideWithValue(FakeAudioEngine()),
        // The test is about the search: the button *Profile* of the sheet reads a profile that never comes.
        profileNeverComes,
      ],
      child: MaterialApp.router(theme: AppTheme.dark, routerConfig: router),
    ),
  );
  await tester.pump();
  await tester.tap(find.text('Open'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  return backend;
}

Future<void> _type(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.pump(const Duration(milliseconds: 450));
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('the sheet has the name of the target', (tester) async {
    await _open(tester);

    expect(find.text('Adding to: My playlist'), findsOneWidget);
  });

  testWidgets('the songs that are there already say Added', (tester) async {
    await _open(tester, addedIds: {'2'});
    await _type(tester, 'daft punk');

    final added = tester
        .widgetList<TrackRow>(find.byType(TrackRow))
        .where((row) => row.isAdded)
        .map((row) => row.track.id);
    expect(added, ['2']);
  });

  testWidgets('Add calls onAdd of the page with the song', (tester) async {
    final songs = <Track>[];
    await _open(
      tester,
      onAdd: (track) async {
        songs.add(track);
        return AddOutcome.added;
      },
    );
    await _type(tester, 'daft punk');

    await tester.tap(find.text('Add').first);
    await tester.pump();

    expect(songs.map((track) => track.title), ['Get Lucky']);
  });

  testWidgets('the link of the banner calls onGoToQueue of the page', (
    tester,
  ) async {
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
  });

  testWidgets(
    'a long list: the sheet still stops 100 from the top (744 high)',
    (tester) async {
      await _open(
        tester,
        tracks: [
          for (var i = 0; i < 12; i++)
            trackRow(id: '$i', title: 'Daft song number $i'),
        ],
      );
      await _type(tester, 'daft');

      expect(find.byType(TrackRow), findsWidgets);
      expect(
        tester.getRect(find.byType(AppBottomSheet)),
        const Rect.fromLTWH(0, 100, 390, 744),
      );
    },
  );

  testWidgets('the profile button closes the sheet and goes to the Profile', (
    tester,
  ) async {
    await _open(tester);

    await tester.tap(
      find.descendant(
        of: find.byType(TrackSearchSheet),
        matching: find.byTooltip('Profile'),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Profile page'), findsOneWidget);
    expect(find.byType(TrackSearchHost), findsNothing);
  });
}
