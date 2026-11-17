import 'dart:async';
import 'dart:convert';

import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/core/clock/clock.dart';
import 'package:app/features/events/event_cover_placeholder.dart';
import 'package:app/data/playlist.dart';
import 'package:app/features/playlists/member_row.dart';
import 'package:app/features/playlists/playlist_invite_sheet.dart';
import 'package:app/features/playlists/playlist_editor_page.dart';
import 'package:app/features/playlists/playlist_members_page.dart';
import 'package:app/features/profile/profile_page.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/app_top_bar.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:app/shared/widgets/status_pill.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The Members page of a playlist (mini phase 5.15), with the playlist of the Figma frame
// "Music Room — Playlist members" (`17:50042`), 390 wide: the owner (Maya Lin, the user), two
// editors and two viewers.

const _id = 'p-members';
final _now = DateTime.utc(2026, 10, 27, 12);

Map<String, Object?> _person(
  String user,
  String name,
  String role, {
  String? avatar,
}) => samplePlaylistMember(
  id: 'row-$user',
  user: user,
  userName: name,
  role: role,
  avatar: avatar,
);

Future<(FakeAuthBackend, GoRouter)> _open(
  WidgetTester tester, {
  String? role = 'OWNER',
  bool withPicture = false,
  bool isPublic = false,
  bool license = true,
  int people = 5,
  String title = 'Late Night Synthesis',
  String? cover,
  FakeAuthBackend? backend,
  String location = '/playlists/$_id/members',
  Size size = const Size(390, 1000),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final fake = backend ?? FakeAuthBackend();
  final me = '${fake.profile['id']}';
  final everybody = [
    _person(me, 'Maya Lin', 'OWNER'),
    _person(
      'u-sara',
      'Sara Chen',
      'EDITOR',
      avatar: withPicture ? 'https://cdn.example.com/sara.jpg' : null,
    ),
    _person('u-julian', 'Julian K.', 'EDITOR'),
    _person('u-devon', 'Devon Vance', 'VIEWER'),
    _person('u-elena', 'Elena Rostova', 'VIEWER'),
  ];
  fake
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken
    ..playlists = [
      samplePlaylist(
        id: _id,
        title: title,
        creator: role == 'OWNER' ? me : 'u-other',
        creatorName: role == 'OWNER' ? 'Maya Lin' : 'Someone Else',
        isPublic: isPublic,
        requiresLicense: license,
        myRole: role,
        members: people,
        tracks: [samplePlaylistTrack(art: cover)],
      ),
    ]
    ..playlistMembers = {_id: everybody.take(people).toList()};
  final router = await pumpApp(
    tester,
    location: location,
    adapter: fake.adapter,
    settleTime: const Duration(milliseconds: 100),
    overrides: [clockProvider.overrideWithValue(() => _now)],
  );
  return (fake, router);
}

Finder _rowOf(String name) => find.ancestor(
  of: find.textContaining(name),
  matching: find.byType(MemberRow),
);

Finder _dotsOf(String name) =>
    find.descendant(of: _rowOf(name), matching: iconNamed('ellipsis_16.svg'));

Future<void> _openMenu(WidgetTester tester, String name) async {
  await tester.tap(_dotsOf(name));
  await tester.pumpAndSettle();
}

Future<void> _choose(WidgetTester tester, String words) async {
  await tester.tap(find.text(words));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pumpAndSettle();
}

Future<ResponseBody> _serverIsOff(RequestOptions options) async {
  throw DioException.connectionError(
    requestOptions: options,
    reason: 'The server is off (a fake, for the test).',
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('the places (Figma 17:50042)', () {
    testWidgets('the top bar: SALA DE MUSICA and Collaborators, 64 high', (
      tester,
    ) async {
      await _open(tester);

      expect(find.byType(PlaylistMembersPage), findsOneWidget);
      expect(find.text('Collaborators'), findsOneWidget);
      expect(find.text('SALA DE MUSICA'), findsOneWidget);
      expect(
        tester.getRect(find.byType(AppTopBar)),
        const Rect.fromLTWH(0, 0, 390, 64),
      );
    });

    testWidgets('the summary card is 20 under the top bar, 350 wide', (
      tester,
    ) async {
      await _open(tester);

      final card = tester.getRect(
        find
            .ancestor(
              of: find.text('Late Night Synthesis'),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect(card.left, 20);
      expect(card.top, 84);
      expect(card.width, 350);
      expect(card.height, 138);
    });

    testWidgets(
      'the title is 14 after the cover of 64, in Plus Jakarta Sans 18',
      (tester) async {
        await _open(tester);

        final title = tester.getRect(find.text('Late Night Synthesis'));
        expect(title.left, 20 + 16 + 64 + 14);
        expect(title.height, 28);
        final style = styleOf(tester, 'Late Night Synthesis');
        expect(style.fontSize, 18);
        expect(style.fontWeight, FontWeight.w600);
        expect(style.letterSpacing, -0.5);
      },
    );

    testWidgets(
      'the summary card has the card color, corners of 12 and the shadow of a card',
      (tester) async {
        await _open(tester);

        final decoration = decorationAround(
          tester,
          find.text('Late Night Synthesis'),
        );
        expect(decoration.color, AppColors.surfaceCard);
        expect(decoration.borderRadius, BorderRadius.circular(12));
        expect(decoration.boxShadow, AppShadows.card);
      },
    );

    testWidgets(
      'a playlist with no picture: the cover is a square of 64 with corners of 8 and a note of 24',
      (tester) async {
        await _open(tester);

        final cover = find.byType(EventCoverPlaceholder);
        expect(tester.getRect(cover), const Rect.fromLTWH(36, 100, 64, 64));
        expect(
          tester
              .widget<ClipRRect>(
                find
                    .ancestor(of: cover, matching: find.byType(ClipRRect))
                    .first,
              )
              .borderRadius,
          BorderRadius.circular(8),
        );
        expectSize(tester, iconNamed('music_note_13.svg'), 16, 24);
      },
    );

    testWidgets(
      'a playlist with a picture: the picture fills the cover; a picture that cannot be loaded shows the note',
      (tester) async {
        await _open(tester, cover: 'https://cdn.example.com/cover.jpg');

        final image = tester.widget<Image>(find.byType(Image));
        expect(image.fit, BoxFit.cover);
        expect(
          (image.image as NetworkImage).url,
          'https://cdn.example.com/cover.jpg',
        );
        await tester.pumpAndSettle();
        expect(find.byType(EventCoverPlaceholder), findsOneWidget);
      },
    );

    testWidgets('a long title takes 2 lines at most and ends with …', (
      tester,
    ) async {
      final long = ('A very long title about nothing at all ' * 6).trim();
      await _open(tester, title: long);

      final text = tester.widget<Text>(find.text(long));
      expect(text.maxLines, 2);
      expect(text.overflow, TextOverflow.ellipsis);
      expect(tester.getRect(find.text(long)).height, 56);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the button Invite a friend: 24 under the card, 52 high', (
      tester,
    ) async {
      await _open(tester);

      expect(
        tester.getRect(find.byType(PrimaryButton)),
        const Rect.fromLTWH(20, 246, 350, 52),
      );
      expect(find.text('Invite a friend'), findsOneWidget);
      expect(iconNamed('user_round_plus.svg'), findsOneWidget);
    });

    testWidgets('5 MEMBERS: 24 under the button, in cyan, tracking 0.8', (
      tester,
    ) async {
      await _open(tester);

      final label = tester.getRect(find.text('5 MEMBERS'));
      expect(label.left, 20);
      expect(label.top, 322);
      expect(label.height, 18);
      final style = styleOf(tester, '5 MEMBERS');
      expect(style.color, AppColors.accentCyan);
      expect(style.letterSpacing, 0.8);
      expect(style.fontSize, 12);
    });

    testWidgets('the people: 24 under the label, 76 high, 12 apart, 350 wide', (
      tester,
    ) async {
      await _open(tester);

      final rows = find.byType(MemberRow);
      expect(rows, findsNWidgets(5));
      for (var i = 0; i < 5; i++) {
        expect(
          tester.getRect(rows.at(i)),
          Rect.fromLTWH(20, 364 + i * 88, 350, 76),
          reason: 'row $i',
        );
      }
    });

    testWidgets('the last person ends 32 above the bottom of the scroll', (
      tester,
    ) async {
      await _open(tester, size: const Size(390, 500));
      final scroll = find.byType(SingleChildScrollView);

      await tester.drag(scroll, const Offset(0, -3000));
      await tester.pumpAndSettle();

      expect(
        tester.getRect(find.byType(MemberRow).last).bottom,
        tester.getRect(scroll).bottom - 32,
      );
    });

    testWidgets('one person: the label says 1 MEMBER', (tester) async {
      await _open(tester, people: 1);

      expect(find.text('1 MEMBER'), findsOneWidget);
      expect(find.byType(MemberRow), findsOneWidget);
    });
  });

  group('the words', () {
    testWidgets(
      'the owner first, then the editors, then the viewers, as the backend gives them',
      (tester) async {
        await _open(tester);

        final names = [
          for (final row in tester.widgetList<MemberRow>(
            find.byType(MemberRow),
          ))
            row.name,
        ];
        expect(names, [
          'Maya Lin (You)',
          'Sara Chen',
          'Julian K.',
          'Devon Vance',
          'Elena Rostova',
        ]);
        expect(
          [
            for (final row in tester.widgetList<MemberRow>(
              find.byType(MemberRow),
            ))
              row.role.name,
          ],
          ['owner', 'editor', 'editor', 'viewer', 'viewer'],
        );
        expect(find.text('Owner'), findsOneWidget);
        expect(find.text('Editor'), findsNWidgets(2));
        expect(find.text('Viewer'), findsNWidgets(2));
      },
    );

    testWidgets('only the user is told (You)', (tester) async {
      await _open(tester);

      expect(find.textContaining('(You)'), findsOneWidget);
    });

    testWidgets(
      'a private playlist with the license: the pills Private (with a lock) and Only invited can edit',
      (tester) async {
        await _open(tester);

        expect(find.text('Private'), findsOneWidget);
        expect(find.text('Only invited can edit'), findsOneWidget);
        expect(find.text('Public'), findsNothing);
        expect(iconNamed('lock_keyhole_12.svg'), findsOneWidget);
        expect(styleOf(tester, 'Private').color, AppColors.statusWarning);
        expect(
          decorationAround(tester, find.text('Private')).color,
          AppColors.surfaceWarningTint,
        );
        expect(
          styleOf(tester, 'Only invited can edit').color,
          AppColors.actionPrimary,
        );
        expect(
          decorationAround(tester, find.text('Only invited can edit')).color,
          AppColors.surfaceTealTint,
        );
      },
    );

    testWidgets('the pills are 6 apart, 16 under the title row', (
      tester,
    ) async {
      await _open(tester);

      final first = tester.getRect(
        find
            .ancestor(
              of: find.text('Private'),
              matching: find.byType(StatusPill),
            )
            .first,
      );
      final second = tester.getRect(
        find
            .ancestor(
              of: find.text('Only invited can edit'),
              matching: find.byType(StatusPill),
            )
            .first,
      );
      expect(second.left - first.right, 6);
      expect(first.top, 84 + 16 + 64 + 16);
    });

    testWidgets(
      'pills that do not fit in a line go on the next line, 6 lower',
      (tester) async {
        await _open(tester, size: const Size(260, 1000));

        final first = tester.getRect(
          find
              .ancestor(
                of: find.text('Private'),
                matching: find.byType(StatusPill),
              )
              .first,
        );
        final second = tester.getRect(
          find
              .ancestor(
                of: find.text('Only invited can edit'),
                matching: find.byType(StatusPill),
              )
              .first,
        );
        expect(second.left, first.left);
        expect(second.top - first.bottom, 6);
      },
    );

    testWidgets('a public playlist with no license: the pill Public only', (
      tester,
    ) async {
      await _open(tester, isPublic: true, license: false);

      expect(find.text('Public'), findsOneWidget);
      expect(find.text('Private'), findsNothing);
      expect(find.text('Only invited can edit'), findsNothing);
      expect(iconNamed('lock_keyhole_12.svg'), findsNothing);
      expect(styleOf(tester, 'Public').color, AppColors.textSoft);
      expect(
        decorationAround(tester, find.text('Public')).color,
        AppColors.surfaceChip,
      );
    });

    testWidgets(
      'the picture of a person is the picture that the backend gives; the others have the default one',
      (tester) async {
        await _open(tester, withPicture: true);

        final rows = tester
            .widgetList<MemberRow>(find.byType(MemberRow))
            .toList();
        expect(rows[1].name, 'Sara Chen');
        expect(rows[1].avatar, isA<NetworkImage>());
        expect(
          (rows[1].avatar! as NetworkImage).url,
          'https://cdn.example.com/sara.jpg',
        );
        expect(rows[0].avatar, isNull);
        expect(rows[2].avatar, isNull);
      },
    );
  });

  group('the owner changes people', () {
    testWidgets('has the three dots on every person but the owner', (
      tester,
    ) async {
      await _open(tester);

      expect(iconNamed('ellipsis_16.svg'), findsNWidgets(4));
      expect(_dotsOf('Maya Lin'), findsNothing);
      for (final name in [
        'Sara Chen',
        'Julian K.',
        'Devon Vance',
        'Elena Rostova',
      ]) {
        expect(_dotsOf(name), findsOneWidget, reason: name);
      }
    });

    testWidgets(
      'a tap on the dots opens the menu under the row; the next rows move down',
      (tester) async {
        await _open(tester);
        final julianBefore = tester.getRect(_rowOf('Julian K.')).top;

        await _openMenu(tester, 'Sara Chen');

        expect(find.text('Make viewer'), findsOneWidget);
        expect(find.text('Remove from playlist'), findsOneWidget);
        // 8 + 100 for the menu.
        expect(tester.getRect(_rowOf('Julian K.')).top, julianBefore + 108);
        expect(tester.getRect(_rowOf('Sara Chen')).height, 76 + 8 + 100);
      },
    );

    testWidgets('a second tap on the dots closes it', (tester) async {
      await _open(tester);
      await _openMenu(tester, 'Sara Chen');

      await _openMenu(tester, 'Sara Chen');

      expect(find.text('Make viewer'), findsNothing);
    });

    testWidgets(
      'one menu at a time: the menu of another person closes the first',
      (tester) async {
        await _open(tester);
        await _openMenu(tester, 'Sara Chen');

        await _openMenu(tester, 'Devon Vance');

        expect(find.text('Make viewer'), findsNothing);
        expect(find.text('Make editor'), findsOneWidget);
        expect(find.text('Remove from playlist'), findsOneWidget);
      },
    );

    testWidgets(
      'Make viewer on an editor: the backend gets the role, the pill says Viewer, the menu closes',
      (tester) async {
        final (backend, _) = await _open(tester);
        await _openMenu(tester, 'Sara Chen');

        await _choose(tester, 'Make viewer');

        expect(backend.changedRoles, [
          {'user': 'u-sara', 'role': 'VIEWER'},
        ]);
        expect(find.text('Make viewer'), findsNothing);
        expect(find.text('Editor'), findsOneWidget);
        expect(find.text('Viewer'), findsNWidgets(3));
        expect(tester.getRect(_rowOf('Julian K.')).top, 364 + 2 * 88);
      },
    );

    testWidgets('Make editor on a viewer', (tester) async {
      final (backend, _) = await _open(tester);
      await _openMenu(tester, 'Devon Vance');

      await _choose(tester, 'Make editor');

      expect(backend.changedRoles, [
        {'user': 'u-devon', 'role': 'EDITOR'},
      ]);
      expect(find.text('Editor'), findsNWidgets(3));
      expect(find.text('Viewer'), findsOneWidget);
    });

    testWidgets(
      'Remove from playlist: the person goes, the label counts 4, the rows close up',
      (tester) async {
        final (backend, _) = await _open(tester);
        await _openMenu(tester, 'Julian K.');

        await _choose(tester, 'Remove from playlist');

        expect(backend.removedMembers, ['u-julian']);
        expect(find.text('Julian K.'), findsNothing);
        expect(find.text('4 MEMBERS'), findsOneWidget);
        expect(find.byType(MemberRow), findsNWidgets(4));
        expect(tester.getRect(_rowOf('Devon Vance')).top, 364 + 2 * 88);
      },
    );

    testWidgets('the last people can all be removed: 1 MEMBER is left', (
      tester,
    ) async {
      await _open(tester, people: 2);
      await _openMenu(tester, 'Sara Chen');

      await _choose(tester, 'Remove from playlist');

      expect(find.text('1 MEMBER'), findsOneWidget);
      expect(iconNamed('ellipsis_16.svg'), findsNothing);
    });

    testWidgets(
      'while a call is on its way the person has no dots and a second call is not made',
      (tester) async {
        final gate = Completer<void>();
        final backend = FakeAuthBackend()
          ..changeRoleAnswer = (options) async {
            await gate.future;
            return jsonAnswer(
              jsonEncode(_person('u-sara', 'Sara Chen', 'VIEWER')),
              200,
            );
          };
        await _open(tester, backend: backend);
        await _openMenu(tester, 'Sara Chen');

        await tester.tap(find.text('Make viewer'));
        await tester.pump(const Duration(milliseconds: 100));

        expect(_dotsOf('Sara Chen'), findsNothing);
        expect(find.text('Make viewer'), findsNothing);
        expect(backend.changedRoles, hasLength(1));

        gate.complete();
        await tester.pumpAndSettle();
        expect(_dotsOf('Sara Chen'), findsOneWidget);
        expect(find.text('Viewer'), findsNWidgets(3));
      },
    );
  });

  group('a problem', () {
    testWidgets(
      'a server that is off: a red banner with Dismiss under the button, the people as they were',
      (tester) async {
        final backend = FakeAuthBackend()..changeRoleAnswer = _serverIsOff;
        await _open(tester, backend: backend);
        await _openMenu(tester, 'Sara Chen');

        await _choose(tester, 'Make viewer');

        final banner = tester.widget<AppBanner>(find.byType(AppBanner));
        expect(banner.kind, AppBannerKind.error);
        expect(banner.linkLabel, 'Dismiss');
        expect(find.text('Editor'), findsNWidgets(2));
        // 24 under the button; the label moves 24 under the banner.
        expect(tester.getRect(find.byType(AppBanner)).top, 246 + 52 + 24);
        expect(
          tester.getRect(find.text('5 MEMBERS')).top,
          tester.getRect(find.byType(AppBanner)).bottom + 24,
        );
      },
    );

    testWidgets('a refusal says the sentence of the backend', (tester) async {
      final backend = FakeAuthBackend()
        ..removeMemberAnswer = (options) async => jsonAnswer(
          '{"error": "Only the playlist creator can remove other members."}',
          403,
        );
      await _open(tester, backend: backend);
      await _openMenu(tester, 'Sara Chen');

      await _choose(tester, 'Remove from playlist');

      expect(
        tester.widget<AppBanner>(find.byType(AppBanner)).message,
        'Only the playlist creator can remove other members.',
      );
      expect(find.byType(MemberRow), findsNWidgets(5));
    });

    testWidgets('Dismiss takes the banner away', (tester) async {
      final backend = FakeAuthBackend()..changeRoleAnswer = _serverIsOff;
      await _open(tester, backend: backend);
      await _openMenu(tester, 'Sara Chen');
      await _choose(tester, 'Make viewer');

      await tester.tap(find.text('Dismiss'));
      await tester.pumpAndSettle();

      expect(find.byType(AppBanner), findsNothing);
      expect(tester.getRect(find.text('5 MEMBERS')).top, 322);
    });

    testWidgets('a new action takes the old banner away', (tester) async {
      final backend = FakeAuthBackend()..changeRoleAnswer = _serverIsOff;
      await _open(tester, backend: backend);
      await _openMenu(tester, 'Sara Chen');
      await _choose(tester, 'Make viewer');
      expect(find.byType(AppBanner), findsOneWidget);
      backend.changeRoleAnswer = null;

      await _openMenu(tester, 'Sara Chen');
      await _choose(tester, 'Make viewer');

      expect(find.byType(AppBanner), findsNothing);
      expect(find.text('Viewer'), findsNWidgets(3));
    });
  });

  group('who sees what', () {
    testWidgets(
      'an editor sees the people and the pills, and no dots and no button Invite a friend',
      (tester) async {
        await _open(tester, role: 'EDITOR');

        expect(find.byType(MemberRow), findsNWidgets(5));
        expect(iconNamed('ellipsis_16.svg'), findsNothing);
        expect(find.text('Invite a friend'), findsNothing);
        expect(find.byType(PrimaryButton), findsNothing);
        // Without the button the label is 24 under the summary card (84 + 138).
        expect(tester.getRect(find.text('5 MEMBERS')).top, 84 + 138 + 24);
        expect(
          tester.getRect(find.byType(MemberRow).first).top,
          222 + 24 + 18 + 24,
        );
      },
    );

    testWidgets('a viewer sees no dots and no button either', (tester) async {
      await _open(tester, role: 'VIEWER');

      expect(iconNamed('ellipsis_16.svg'), findsNothing);
      expect(find.text('Invite a friend'), findsNothing);
    });

    testWidgets(
      'a user who only sees a public playlist (no role): the people, and no dots',
      (tester) async {
        await _open(tester, role: null, isPublic: true, license: false);

        expect(find.byType(MemberRow), findsNWidgets(5));
        expect(iconNamed('ellipsis_16.svg'), findsNothing);
        expect(find.text('Invite a friend'), findsNothing);
        expect(find.text('Public'), findsOneWidget);
      },
    );
  });

  group('loading and problems of the page', () {
    testWidgets('while it loads: a spinner, no people', (tester) async {
      final gate = Completer<ResponseBody>();
      final backend = FakeAuthBackend()
        ..playlistDetailAnswer = (options) => gate.future;
      await tester.binding.setSurfaceSize(const Size(390, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final fake = backend
        ..validAccess = fakeLogin.accessToken
        ..validRefresh = fakeLogin.refreshToken;
      await pumpApp(
        tester,
        location: '/playlists/$_id/members',
        adapter: fake.adapter,
        settle: false,
        overrides: [clockProvider.overrideWithValue(() => _now)],
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(MemberRow), findsNothing);
      expect(find.text('Collaborators'), findsOneWidget);
      // 64 for the top bar, 20 of padding, 56 more; in the middle of the width.
      final spinner = tester.getRect(find.byType(CircularProgressIndicator));
      expect(spinner.top, 64 + 20 + 56);
      expect(spinner.center.dx, 195);
    });

    testWidgets('while it loads a screen reader hears Loading the people', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final gate = Completer<ResponseBody>();
      final backend = FakeAuthBackend()
        ..validAccess = fakeLogin.accessToken
        ..validRefresh = fakeLogin.refreshToken
        ..playlistDetailAnswer = (options) => gate.future;
      await pumpApp(
        tester,
        location: '/playlists/$_id/members',
        adapter: backend.adapter,
        settle: false,
        overrides: [clockProvider.overrideWithValue(() => _now)],
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.bySemanticsLabel('Loading the people'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('a playlist that is not there: a banner with Try again', (
      tester,
    ) async {
      await _open(tester, location: '/playlists/not-a-playlist/members');

      expect(find.byType(AppBanner), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.byType(MemberRow), findsNothing);
    });
  });

  group('the way in and the way out', () {
    testWidgets(
      'N Members of the editor opens the page, and the arrow comes back to the editor',
      (tester) async {
        await _open(tester, location: '/playlists/$_id');
        expect(find.byType(PlaylistEditorPage), findsOneWidget);

        await tester.tap(find.text('5 Members'));
        await tester.pumpAndSettle();
        expect(find.byType(PlaylistMembersPage), findsOneWidget);

        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();

        expect(find.byType(PlaylistMembersPage), findsNothing);
        expect(find.byType(PlaylistEditorPage), findsOneWidget);
      },
    );

    testWidgets('Collaborator Settings opens it too', (tester) async {
      await _open(tester, location: '/playlists/$_id');

      await tester.tap(find.text('Collaborator Settings'));
      await tester.pumpAndSettle();

      expect(find.byType(PlaylistMembersPage), findsOneWidget);
    });

    testWidgets(
      'the page opened by its address: the arrow goes to the editor',
      (tester) async {
        await _open(tester);

        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();

        expect(find.byType(PlaylistEditorPage), findsOneWidget);
      },
    );

    testWidgets('the profile button goes to the Profile tab', (tester) async {
      await _open(tester);

      await tester.tap(find.byTooltip('Profile'));
      await tester.pumpAndSettle();

      expect(find.byType(ProfilePage), findsOneWidget);
    });

    testWidgets(
      'a person removed here is gone from the editor too, and the count is lower',
      (tester) async {
        await _open(tester, location: '/playlists/$_id');
        await tester.tap(find.text('5 Members'));
        await tester.pumpAndSettle();
        await _openMenu(tester, 'Elena Rostova');
        await _choose(tester, 'Remove from playlist');

        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();

        expect(find.text('4 Members'), findsOneWidget);
        expect(find.text('5 Members'), findsNothing);
      },
    );
  });

  group('Invite a friend (mini phase 5.16)', () {
    // The fake backend has two friends of the user: Bob Dylan and dina Lopez.
    Future<void> openSheet(WidgetTester tester) async {
      await tester.tap(find.text('Invite a friend'));
      await tester.pumpAndSettle();
    }

    Future<void> addFriends(WidgetTester tester, List<String> names) async {
      for (final name in names) {
        await tester.tap(find.text(name));
        await tester.pump();
      }
      await tester.tap(
        find.descendant(
          of: find.byType(PlaylistInviteHost),
          matching: find.byType(PrimaryButton),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
    }

    testWidgets('a tap on the button opens the sheet Invite friends', (
      tester,
    ) async {
      await _open(tester);

      await openSheet(tester);

      expect(find.byType(PlaylistInviteHost), findsOneWidget);
      expect(find.text('Invite friends'), findsOneWidget);
      expect(find.byType(PlaylistMembersPage), findsOneWidget);
    });

    testWidgets(
      'friends that are added: the sheet closes, they are in the list, the label counts them and a green line says how many',
      (tester) async {
        final (backend, _) = await _open(tester);
        await openSheet(tester);

        await addFriends(tester, ['Bob Dylan', 'dina Lopez']);

        expect(backend.invitedMembers.map((body) => body['user_id']), [
          'u-bob',
          'u-dina',
        ]);
        expect(find.byType(PlaylistInviteHost), findsNothing);
        expect(find.text('7 MEMBERS'), findsOneWidget);
        expect(find.byType(MemberRow), findsNWidgets(7));
        expect(find.text('Bob Dylan'), findsOneWidget);
        final banner = tester.widget<AppBanner>(find.byType(AppBanner));
        expect(banner.kind, AppBannerKind.success);
        expect(banner.message, 'Added 2 collaborators.');
        expect(banner.linkLabel, 'Dismiss');
      },
    );

    testWidgets(
      'the new people are editors by default, 24 under the button, and the green line is 24 above the label',
      (tester) async {
        await _open(tester);
        await openSheet(tester);

        await addFriends(tester, ['Bob Dylan']);

        final rows = tester
            .widgetList<MemberRow>(find.byType(MemberRow))
            .toList();
        // The owner, then the editors (the new one after the old ones), then the viewers.
        expect(rows[3].name, 'Bob Dylan');
        expect(rows[3].role, PlaylistRole.editor);
        expect(tester.getRect(find.byType(AppBanner)).top, 246 + 52 + 24);
        expect(
          tester.getRect(find.text('6 MEMBERS')).top,
          tester.getRect(find.byType(AppBanner)).bottom + 24,
        );
        expect(find.text('Added 1 collaborator.'), findsOneWidget);
      },
    );

    testWidgets('closing the sheet without adding changes nothing', (
      tester,
    ) async {
      final (backend, _) = await _open(tester);
      await openSheet(tester);

      await tester.tapAt(const Offset(195, 40));
      await tester.pumpAndSettle();

      expect(find.byType(PlaylistInviteHost), findsNothing);
      expect(find.byType(AppBanner), findsNothing);
      expect(find.text('5 MEMBERS'), findsOneWidget);
      expect(backend.invitedMembers, isEmpty);
    });

    testWidgets('Dismiss takes the green line away', (tester) async {
      await _open(tester);
      await openSheet(tester);
      await addFriends(tester, ['Bob Dylan']);

      await tester.tap(find.text('Dismiss'));
      await tester.pumpAndSettle();

      expect(find.byType(AppBanner), findsNothing);
      expect(tester.getRect(find.text('6 MEMBERS')).top, 322);
    });

    testWidgets('a second invitation tells its own number', (tester) async {
      await _open(tester);
      await openSheet(tester);
      await addFriends(tester, ['Bob Dylan']);
      await openSheet(tester);

      await addFriends(tester, ['dina Lopez']);

      expect(find.text('Added 1 collaborator.'), findsOneWidget);
      expect(find.byType(AppBanner), findsOneWidget);
      expect(find.text('7 MEMBERS'), findsOneWidget);
    });

    testWidgets('a friend who is added is not in the list of the next sheet', (
      tester,
    ) async {
      await _open(tester);
      await openSheet(tester);
      await addFriends(tester, ['Bob Dylan']);

      await openSheet(tester);

      expect(
        find.descendant(
          of: find.byType(PlaylistInviteHost),
          matching: find.text('Bob Dylan'),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byType(PlaylistInviteHost),
          matching: find.text('dina Lopez'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a new action takes the green line away', (tester) async {
      await _open(tester);
      await openSheet(tester);
      await addFriends(tester, ['Bob Dylan']);
      expect(find.text('Added 1 collaborator.'), findsOneWidget);

      await _openMenu(tester, 'Devon Vance');
      await _choose(tester, 'Make editor');

      expect(find.text('Added 1 collaborator.'), findsNothing);
    });

    testWidgets('opening the sheet takes the old red banner away', (
      tester,
    ) async {
      final backend = FakeAuthBackend()..changeRoleAnswer = _serverIsOff;
      await _open(tester, backend: backend);
      await _openMenu(tester, 'Sara Chen');
      await _choose(tester, 'Make viewer');
      expect(find.byType(AppBanner), findsOneWidget);

      await openSheet(tester);
      await tester.tapAt(const Offset(195, 40));
      await tester.pumpAndSettle();

      expect(find.byType(AppBanner), findsNothing);
    });

    testWidgets('opening the sheet closes an open menu', (tester) async {
      await _open(tester);
      await _openMenu(tester, 'Sara Chen');
      expect(find.text('Make viewer'), findsOneWidget);

      await openSheet(tester);
      await tester.tapAt(const Offset(195, 40));
      await tester.pumpAndSettle();

      expect(find.text('Make viewer'), findsNothing);
    });

    testWidgets(
      'the invited friends show in the editor too: the number of Members',
      (tester) async {
        await _open(tester, location: '/playlists/$_id');
        await tester.tap(find.text('5 Members'));
        await tester.pumpAndSettle();
        await openSheet(tester);
        await addFriends(tester, ['Bob Dylan', 'dina Lopez']);

        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();

        expect(find.text('7 Members'), findsOneWidget);
      },
    );
  });
}
