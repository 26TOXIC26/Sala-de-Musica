import 'dart:async';
import 'dart:convert';

import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/core/clock/clock.dart';
import 'package:app/features/events/event_cover_placeholder.dart';
import 'package:app/features/playlists/editor_command_bar.dart';
import 'package:app/features/playlists/editor_header_card.dart';
import 'package:app/features/playlists/editor_track_row.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The editor with the cases that Figma does not draw (mini phase 5.9): loading, a problem and
// *Try again*, a playlist that is not there, a playlist with no song, the roles, the people,
// songs with missing words, and the pictures.

const _id = 'p-states';
final _now = DateTime.utc(2026, 10, 27, 12);

Map<String, Object?> _playlist({
  String title = 'My Crate',
  bool isPublic = true,
  bool requiresLicense = false,
  String? role = 'OWNER',
  int? tracksCount,
  List<Map<String, Object?>>? tracks,
}) => samplePlaylist(
  id: _id,
  title: title,
  creatorName: 'Maya',
  isPublic: isPublic,
  requiresLicense: requiresLicense,
  myRole: role,
  tracksCount: tracksCount,
  tracks: tracks ?? [],
);

Future<FakeAuthBackend> _open(
  WidgetTester tester, {
  FakeAuthBackend? backend,
  Map<String, Object?>? playlist,
  List<Map<String, Object?>>? members,
  bool settle = true,
  String id = _id,
}) async {
  tester.view.physicalSize = const Size(390, 1200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final fake = backend ?? FakeAuthBackend();
  fake
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken;
  if (playlist != null) fake.playlists = [playlist];
  if (members != null) fake.playlistMembers = {_id: members};
  await pumpApp(
    tester,
    location: '/playlists/$id',
    adapter: fake.adapter,
    settle: settle,
    settleTime: const Duration(milliseconds: 100),
    overrides: [clockProvider.overrideWithValue(() => _now)],
  );
  return fake;
}

List<Map<String, Object?>> _people(int count) => [
  for (var i = 0; i < count; i++)
    samplePlaylistMember(
      id: 'm$i',
      user: 'u$i',
      userName: 'Person${String.fromCharCode(65 + i % 26)}',
      role: i == 0 ? 'OWNER' : 'EDITOR',
    ),
];

/// The backend breaks (a 500): a problem that is **not** the network. (A server that cannot be reached
/// is the offline mode now, which keeps the change on the phone: see `playlist_editor_offline_test.dart`.)
Future<ResponseBody> _serverFails(RequestOptions options) async =>
    jsonAnswer('{"detail":"The server broke."}', 500);

void main() {
  setUpAll(loadAppFonts);

  group('loading and problems', () {
    testWidgets(
      'while it loads: the header and a spinner, no card and no list',
      (tester) async {
        final answer = Completer<ResponseBody>();
        final backend = FakeAuthBackend()
          ..playlists = [_playlist()]
          ..playlistDetailAnswer = (options) => answer.future;
        await _open(tester, backend: backend, settle: false);
        await tester.pump(const Duration(milliseconds: 300));

        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is CircularProgressIndicator &&
                widget.semanticsLabel == 'Loading playlist',
          ),
          findsOneWidget,
        );
        expect(find.byType(EditorHeaderCard), findsNothing);
        expect(find.byType(EditorCommandBar), findsNothing);
        expect(find.text('Playlists'), findsWidgets);
        // The spinner sits 48 under the top of the page body.
        expect(
          tester.getRect(find.byType(CircularProgressIndicator)).top,
          tester.getRect(find.byType(CustomScrollView)).top + 48,
        );

        answer.complete(jsonAnswer(jsonEncode(_playlist()), 200));
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.byType(EditorHeaderCard), findsOneWidget);
      },
    );

    testWidgets(
      'a playlist that is not there (404): a banner with the sentence and '
      'Try again',
      (tester) async {
        await _open(tester, id: 'not-a-playlist');

        expect(find.byType(AppBanner), findsOneWidget);
        expect(find.text('Try again'), findsOneWidget);
        expect(find.byType(EditorHeaderCard), findsNothing);
      },
    );

    testWidgets('the banner is 16 under the header, 20 from the sides', (
      tester,
    ) async {
      await _open(tester, id: 'not-a-playlist');

      final banner = tester.getRect(find.byType(AppBanner));
      expect(banner.left, 20);
      expect(banner.width, 350);
      expect(banner.top, 80);
    });

    testWidgets(
      'a server that fails, then is back: Try again shows the playlist',
      (tester) async {
        var serverIsBack = false;
        final backend = FakeAuthBackend()
          ..playlists = [_playlist(title: 'Back again')]
          ..playlistDetailAnswer = (options) async {
            if (!serverIsBack) return _serverFails(options);
            return jsonAnswer(jsonEncode(_playlist(title: 'Back again')), 200);
          };
        await _open(tester, backend: backend);
        expect(find.text('Try again'), findsOneWidget);

        serverIsBack = true;
        await tester.tap(find.text('Try again'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.byType(AppBanner), findsNothing);
        expect(find.text('Back again'), findsOneWidget);
        expect(backend.playlistDetailCalls, 2);
      },
    );

    testWidgets('the people fail: the page is the problem, not half a page', (
      tester,
    ) async {
      final backend = FakeAuthBackend()
        ..playlists = [_playlist()]
        ..playlistMembersAnswer = _serverFails;
      await _open(tester, backend: backend);

      expect(find.byType(AppBanner), findsOneWidget);
      expect(find.byType(EditorHeaderCard), findsNothing);
    });
  });

  group('a playlist with no song', () {
    testWidgets('says so, with a sentence, and keeps the two big buttons', (
      tester,
    ) async {
      await _open(tester, playlist: _playlist());

      expect(find.text('No songs yet'), findsOneWidget);
      expect(
        find.text('Add the first song with the button below.'),
        findsOneWidget,
      );
      expect(find.byType(EditorTrackRow), findsNothing);
      expect(find.byType(EditorCommandBar), findsOneWidget);
    });

    testWidgets('the card says 0 tracks, with no length', (tester) async {
      await _open(tester, playlist: _playlist());

      expect(
        tester
            .widget<RichText>(
              find.textContaining('Curated by', findRichText: true),
            )
            .text
            .toPlainText(),
        'Curated by Maya · 0 tracks',
      );
    });

    testWidgets('the box has the card color, corners of 12, and 24 inside', (
      tester,
    ) async {
      await _open(tester, playlist: _playlist());

      final box = tester.getRect(
        find
            .ancestor(
              of: find.text('No songs yet'),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect(box.left, 20);
      expect(box.width, 350);
      expect(box.top, 296);
      expect(tester.getRect(find.text('No songs yet')).top, 296 + 24);
      final decoration = decorationAround(tester, find.text('No songs yet'));
      expect(decoration.color, AppColors.surfaceCard);
      expect(decoration.borderRadius, BorderRadius.circular(12));
      expect(decoration.boxShadow, AppShadows.subtle);
    });

    testWidgets('the two lines are centered, 4 apart, with the soft look', (
      tester,
    ) async {
      await _open(tester, playlist: _playlist());

      final title = find.text('No songs yet');
      final sentence = find.text('Add the first song with the button below.');
      expect(tester.widget<Text>(title).textAlign, TextAlign.center);
      expect(tester.widget<Text>(sentence).textAlign, TextAlign.center);
      expect(styleOf(tester, 'No songs yet').height, 20 / 14);
      expect(styleOf(tester, 'No songs yet').letterSpacing, 0.14);
      final soft = styleOf(tester, 'Add the first song with the button below.');
      expect(soft.color, AppColors.textSoft);
      expect(soft.letterSpacing, 0.12);
      expect(tester.getRect(sentence).top - tester.getRect(title).bottom, 4);
    });
  });

  group('the roles and the hint', () {
    testWidgets('the owner can move songs: the hint is there', (tester) async {
      await _open(tester, playlist: _playlist());

      expect(find.text('Press & drag handles to reorder'), findsOneWidget);
    });

    testWidgets('a viewer of a playlist with the license cannot: no hint', (
      tester,
    ) async {
      await _open(
        tester,
        playlist: _playlist(role: 'VIEWER', requiresLicense: true),
      );

      expect(find.text('Press & drag handles to reorder'), findsNothing);
      expect(find.text('QUEUE ORDER'), findsOneWidget);
    });

    testWidgets('an editor of a playlist with the license can', (tester) async {
      await _open(
        tester,
        playlist: _playlist(role: 'EDITOR', requiresLicense: true),
      );

      expect(find.text('Press & drag handles to reorder'), findsOneWidget);
    });

    testWidgets(
      'a viewer of a playlist with no license can (everybody who sees it can '
      'edit)',
      (tester) async {
        await _open(tester, playlist: _playlist(role: 'VIEWER'));

        expect(find.text('Press & drag handles to reorder'), findsOneWidget);
      },
    );

    testWidgets(
      'a user who only sees a public playlist, with the license: no hint',
      (tester) async {
        await _open(
          tester,
          playlist: _playlist(role: null, requiresLicense: true),
        );

        expect(find.text('Press & drag handles to reorder'), findsNothing);
      },
    );
  });

  group('the people', () {
    testWidgets('one person: 1 Member and one face', (tester) async {
      await _open(tester, playlist: _playlist(), members: _people(1));

      expect(find.text('1 Member'), findsOneWidget);
      expect(find.text('P'), findsOneWidget);
      expect(find.textContaining('+'), findsNothing);
    });

    testWidgets('four people: four faces and no bubble', (tester) async {
      await _open(tester, playlist: _playlist(), members: _people(4));

      expect(find.text('4 Members'), findsOneWidget);
      expect(find.text('P'), findsNWidgets(4));
      expect(find.textContaining('+'), findsNothing);
    });

    testWidgets('five people: four faces and +1', (tester) async {
      await _open(tester, playlist: _playlist(), members: _people(5));

      expect(find.text('5 Members'), findsOneWidget);
      expect(find.text('+1'), findsOneWidget);
    });

    testWidgets('twelve people: four faces and +8', (tester) async {
      await _open(tester, playlist: _playlist(), members: _people(12));

      expect(find.text('12 Members'), findsOneWidget);
      expect(find.text('+8'), findsOneWidget);
    });

    testWidgets(
      'the faces are the first letters of the names, in the order of the '
      'backend',
      (tester) async {
        await _open(
          tester,
          playlist: _playlist(),
          members: [
            samplePlaylistMember(id: 'a', userName: 'maya'),
            samplePlaylistMember(id: 'b', userName: 'Sara', role: 'EDITOR'),
            samplePlaylistMember(id: 'c', userName: '李雷', role: 'VIEWER'),
          ],
        );

        for (final letter in ['M', 'S', '李']) {
          expect(find.text(letter), findsOneWidget, reason: letter);
        }
        expect(
          tester.getRect(find.text('M')).left,
          lessThan(tester.getRect(find.text('S')).left),
        );
      },
    );
  });

  group('the card for other playlists', () {
    testWidgets('a private playlist says Private', (tester) async {
      await _open(tester, playlist: _playlist(isPublic: false));

      expect(find.text('Private'), findsOneWidget);
      expect(find.text('Public'), findsNothing);
    });

    testWidgets(
      'the number of songs is the count of the backend, the length is the sum '
      'of the songs that came',
      (tester) async {
        await _open(
          tester,
          playlist: _playlist(
            tracksCount: 28,
            tracks: [
              samplePlaylistTrack(id: 'a', duration: 3600),
              samplePlaylistTrack(id: 'b', duration: 3000),
            ],
          ),
        );

        expect(
          tester
              .widget<RichText>(
                find.textContaining('Curated by', findRichText: true),
              )
              .text
              .toPlainText(),
          'Curated by Maya · 28 tracks · 1 hr 50 min',
        );
      },
    );

    testWidgets('one song is 1 track', (tester) async {
      await _open(
        tester,
        playlist: _playlist(tracks: [samplePlaylistTrack(duration: 60)]),
      );

      expect(
        tester
            .widget<RichText>(
              find.textContaining('Curated by', findRichText: true),
            )
            .text
            .toPlainText(),
        'Curated by Maya · 1 track · 1 min',
      );
    });

    testWidgets('a song of a few seconds still gives 1 min', (tester) async {
      await _open(
        tester,
        playlist: _playlist(tracks: [samplePlaylistTrack(duration: 3)]),
      );

      expect(
        tester
            .widget<RichText>(
              find.textContaining('Curated by', findRichText: true),
            )
            .text
            .toPlainText(),
        'Curated by Maya · 1 track · 1 min',
      );
    });
  });

  group('songs with missing words', () {
    testWidgets('a song with no length has no box for it', (tester) async {
      await _open(
        tester,
        playlist: _playlist(tracks: [samplePlaylistTrack(duration: 0)]),
      );

      expect(find.text('0:00'), findsNothing);
      expect(find.text('Resonance'), findsOneWidget);
    });

    testWidgets(
      'an account that is gone: the song has no line about who added it',
      (tester) async {
        await _open(
          tester,
          playlist: _playlist(
            tracks: [samplePlaylistTrack(addedBy: '', addedByName: null)],
          ),
        );

        expect(find.textContaining('Added by'), findsNothing);
        expect(tester.getSize(find.byType(EditorTrackRow)).height, 64);
      },
    );

    testWidgets('a song with no time says only who added it', (tester) async {
      final song = samplePlaylistTrack(addedByName: 'Bob Dylan');
      song.remove('added_at');
      await _open(tester, playlist: _playlist(tracks: [song]));

      expect(find.text('Added by Bob Dylan'), findsOneWidget);
      expect(styleOf(tester, 'Added by Bob Dylan').color, AppColors.textSoft);
    });
  });

  group('the pictures', () {
    testWidgets(
      'the header card has the cover of the first song that has one; a song '
      'with no cover shows the music note',
      (tester) async {
        await _open(
          tester,
          playlist: _playlist(
            tracks: [
              samplePlaylistTrack(id: 'a', title: 'No cover'),
              samplePlaylistTrack(
                id: 'b',
                title: 'Has cover',
                art: 'https://img.test/b.jpg',
              ),
            ],
          ),
        );

        final images = tester
            .widgetList<Image>(find.byType(Image))
            .map((i) => i.image)
            .toList();
        // The header card, then the second row (the first has no cover).
        expect(images, [
          const NetworkImage('https://img.test/b.jpg'),
          const NetworkImage('https://img.test/b.jpg'),
        ]);
        expect(
          find.descendant(
            of: find.byType(EditorTrackRow).first,
            matching: find.byType(EventCoverPlaceholder),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('a playlist with no cover at all: music notes everywhere', (
      tester,
    ) async {
      await _open(tester, playlist: _playlist(tracks: [samplePlaylistTrack()]));

      expect(find.byType(Image), findsNothing);
      expect(find.byType(EventCoverPlaceholder), findsNWidgets(2));
    });
  });
}
