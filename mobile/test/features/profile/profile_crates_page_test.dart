import 'dart:async';
import 'dart:convert';

import 'package:app/app/router/app_routes.dart';
import 'package:app/features/playlists/playlist_editor_page.dart';
import 'package:app/features/playlists/playlists_page.dart';
import 'package:app/features/profile/crate_collection.dart';
import 'package:app/features/profile/private_vault_card.dart';
import 'package:app/features/profile/profile_layer_card.dart';
import 'package:app/features/profile/profile_section_title.dart';
import 'package:app/features/profile/profile_stats_row.dart';
import 'package:app/features/profile/public_information_card.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/list_states.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// Mini phase 6.4: the real numbers of the Profile page (the rooms the user made, their
// public playlists, their friends) and their crates (*Curated Vinyl Crates*, the bottom of
// the Figma frame `1:1569`). The user of the tests is Maya ([sampleUserId]).

/// A window as wide as the Figma frame and tall enough for the whole page.
Future<(FakeAuthBackend, GoRouter)> _open(
  WidgetTester tester, {
  FakeAuthBackend? backend,
  Size size = const Size(390, 2000),
  bool settle = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final fake = backend ?? FakeAuthBackend();
  fake
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken;
  final router = await pumpApp(
    tester,
    location: AppRoutes.profile,
    adapter: fake.adapter,
    settle: settle,
  );
  if (!settle) await tester.pump(const Duration(milliseconds: 300));
  return (fake, router);
}

Future<ResponseBody> _serverIsOff(RequestOptions options) async {
  throw DioException.connectionError(
    requestOptions: options,
    reason: 'The server is off (a fake, for the test).',
  );
}

/// Maya made 3 rooms and 3 playlists (2 public, 1 private); Bob made a room and a
/// playlist.
FakeAuthBackend _withCrates() {
  return FakeAuthBackend()
    ..events = [
      sampleEvent(id: 'e-1', title: 'Mine 1'),
      sampleEvent(id: 'e-2', title: 'Theirs', creator: 'u-bob'),
      sampleEvent(id: 'e-3', title: 'Mine 2'),
      sampleEvent(id: 'e-4', title: 'Mine 3'),
    ]
    ..playlists = [
      samplePlaylist(
        id: 'p-old',
        title: 'Old Crate',
        creator: sampleUserId,
        creatorName: 'Maya Lin',
        updatedAt: '2026-10-01T10:00:00Z',
      ),
      samplePlaylist(
        id: 'p-new',
        title: 'Late Night Synthesis',
        creator: sampleUserId,
        creatorName: 'Maya Lin',
        description: 'Analog Modular & Drone\nand more',
        updatedAt: '2026-10-25T10:00:00Z',
      ),
      samplePlaylist(
        id: 'p-private',
        title: 'Private Crate',
        creator: sampleUserId,
        creatorName: 'Maya Lin',
        isPublic: false,
        description: '',
        updatedAt: '2026-10-20T10:00:00Z',
      ),
      samplePlaylist(),
    ];
}

ProfileStatsRow _stats(WidgetTester tester) =>
    tester.widget<ProfileStatsRow>(find.byType(ProfileStatsRow));

List<String> _crateTitles(WidgetTester tester) => [
  for (final card in tester.widgetList<CrateCard>(find.byType(CrateCard)))
    card.title,
];

void main() {
  setUpAll(loadAppFonts);

  group('the numbers', () {
    testWidgets('the rooms Maya made, her public playlists and her friends', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _open(tester, backend: _withCrates());

      final stats = _stats(tester);
      expect((stats.roomsHosted, stats.sharedCrates, stats.friends), (3, 2, 2));
      for (final label in const [
        'Rooms Hosted: 3',
        'Shared Crates: 2',
        'Friends: 2',
      ]) {
        expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
      }
      handle.dispose();
    });

    testWidgets(
      'the data of the sample: 1 room, no playlist of hers, 2 friends (not the waiting ones)',
      (tester) async {
        await _open(tester);

        final stats = _stats(tester);
        expect(
          (stats.roomsHosted, stats.sharedCrates, stats.friends),
          (1, 0, 2),
        );
      },
    );

    testWidgets('a list that cannot be read gives a dash for its number only', (
      tester,
    ) async {
      final backend = _withCrates()
        ..eventsAnswer = _serverIsOff
        ..friendshipsAnswer = _serverIsOff;
      await _open(tester, backend: backend);

      final stats = _stats(tester);
      expect(
        (stats.roomsHosted, stats.sharedCrates, stats.friends),
        (null, 2, null),
      );
      expect(
        find.descendant(
          of: find.byType(ProfileStatsRow),
          matching: find.text('–'),
        ),
        findsNWidgets(2),
      );
    });

    testWidgets(
      'the row: 8 under the bio, 8 above the genres, 318 x 50 inside the card',
      (tester) async {
        await _open(tester);

        final card = tester.getRect(find.byType(PublicInformationCard));
        final bio = tester.getRect(
          find
              .descendant(
                of: find.byType(PublicInformationCard),
                matching: find.byType(ProfileTextBox),
              )
              .first,
        );
        final row = tester.getRect(find.byType(ProfileStatsRow));
        expect(row.left, card.left + 16);
        expect(row.size, const Size(318, 50));
        expect(row.top, bio.bottom + 8);
        // The genres: 8 apart, and 4 above their small title.
        expect(
          tester.getRect(find.text('Signature Genre Palette')).top,
          row.bottom + 8 + 4,
        );
      },
    );
  });

  group('the crates', () {
    testWidgets(
      'the playlists Maya made (also the private one), the newest first, the first 2',
      (tester) async {
        await _open(tester, backend: _withCrates());

        expect(_crateTitles(tester), ['Late Night Synthesis', 'Private Crate']);
        expect(find.text('Curated Vinyl Crates'), findsOneWidget);
        expect(find.text('View all (3)'), findsOneWidget);
        final cards = tester
            .widgetList<CrateCard>(find.byType(CrateCard))
            .toList();
        // The first line of the description, else the first two artists.
        expect(cards[0].subtitle, 'Analog Modular & Drone');
        expect(cards[1].subtitle, 'HOME, M83');
        expect(cards[0].tracksCount, 3);
        expect(find.text('Old Crate'), findsNothing);
        expect(find.text('Late Night Coding Radio'), findsNothing);
      },
    );

    testWidgets(
      'the places: 36 under the last layer, View all at the right, the cards 8 under the title',
      (tester) async {
        await _open(tester, backend: _withCrates());

        final vault = tester.getRect(find.byType(PrivateVaultCard));
        final label = tester.getRect(find.text('CRATE COLLECTION'));
        expect(label.left, 20);
        expect(label.top, vault.bottom + 36);
        final title = tester.getRect(find.byType(ProfileSectionTitle).last);
        expect((title.left, title.width), (20, 350));
        final link = tester.getRect(find.byType(ViewAllLink));
        expect(link.right, 370);
        expect(link.top, label.top + 12);
        final cards = find.byType(CrateCard);
        expect(
          tester.getRect(cards.first),
          Rect.fromLTWH(20, label.top + 40 + 8, 171, 219),
        );
        expect(
          tester.getRect(cards.last),
          Rect.fromLTWH(199, label.top + 40 + 8, 171, 219),
        );
      },
    );

    testWidgets('one crate: one card, as wide as one column', (tester) async {
      final backend = FakeAuthBackend()
        ..playlists = [
          samplePlaylist(id: 'p-1', title: 'Only One', creator: sampleUserId),
        ];
      await _open(tester, backend: backend);

      expect(_crateTitles(tester), ['Only One']);
      expect(find.text('View all (1)'), findsOneWidget);
      expect(tester.getSize(find.byType(CrateCard)), const Size(171, 219));
    });

    testWidgets('no crate: a short sentence, and View all (0)', (tester) async {
      await _open(tester);

      expect(
        find.text('No crates yet. Make a playlist in the Library.'),
        findsOneWidget,
      );
      expect(find.byType(CrateCard), findsNothing);
      expect(find.text('View all (0)'), findsOneWidget);
      final note = tester.getRect(find.byType(EmptyNote));
      final label = tester.getRect(find.text('CRATE COLLECTION'));
      expect((note.left, note.width), (20, 350));
      expect(note.top, label.top + 40 + 8);
    });

    testWidgets(
      'a tap on a card opens its editor (a page of the Library tab)',
      (tester) async {
        final (_, router) = await _open(tester, backend: _withCrates());

        await tester.tap(find.text('Late Night Synthesis'));
        await tester.pumpAndSettle();

        expect(find.byType(PlaylistEditorPage), findsOneWidget);
        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          '/playlists/p-new',
        );
      },
    );

    testWidgets('View all opens the Library', (tester) async {
      final (_, router) = await _open(tester, backend: _withCrates());

      await tester.tap(find.text('View all (3)'));
      await tester.pumpAndSettle();

      expect(find.byType(PlaylistsPage), findsOneWidget);
      expect(router.routerDelegate.currentConfiguration.uri.path, '/playlists');
    });

    testWidgets(
      'while the playlists come: a spinner, no View all, and a dash for the shared crates',
      (tester) async {
        final handle = tester.ensureSemantics();
        final gate = Completer<ResponseBody>();
        final backend = _withCrates()
          ..playlistsAnswer = (options) => gate.future;
        await _open(tester, backend: backend, settle: false);
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.bySemanticsLabel('Loading your crates'), findsOneWidget);
        expect(find.byType(ViewAllLink), findsNothing);
        expect(_stats(tester).sharedCrates, isNull);
        final spinner = tester.getRect(find.byType(ListSpinner));
        final label = tester.getRect(find.text('CRATE COLLECTION'));
        expect(spinner.top, label.top + 40 + 8);

        backend.playlistsAnswer = null;
        gate.complete(jsonAnswer(jsonEncode(backend.playlists), 200));
        await tester.pumpAndSettle();
        expect(_crateTitles(tester), ['Late Night Synthesis', 'Private Crate']);
        handle.dispose();
      },
    );

    testWidgets(
      'playlists that cannot be read: the error banner with Try again, then the crates when the server is back',
      (tester) async {
        final backend = _withCrates()..playlistsAnswer = _serverIsOff;
        await _open(tester, backend: backend);

        final banner = tester.widget<AppBanner>(find.byType(AppBanner));
        expect(banner.kind, AppBannerKind.error);
        expect(banner.linkLabel, 'Try again');
        expect(find.byType(ViewAllLink), findsNothing);
        expect(find.byType(CrateCard), findsNothing);
        final label = tester.getRect(find.text('CRATE COLLECTION'));
        expect(tester.getRect(find.byType(AppBanner)).top, label.top + 40 + 8);

        backend.playlistsAnswer = null;
        await tester.tap(find.text('Try again'));
        await tester.pumpAndSettle();

        expect(find.byType(AppBanner), findsNothing);
        expect(_crateTitles(tester), ['Late Night Synthesis', 'Private Crate']);
        expect(_stats(tester).sharedCrates, 2);
      },
    );
  });
}
