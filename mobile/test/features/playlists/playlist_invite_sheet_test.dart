import 'dart:async';

import 'package:app/app/theme/app_colors.dart';
import 'package:app/core/clock/clock.dart';
import 'package:app/features/events/invite_friend_row.dart';
import 'package:app/features/playlists/member_row.dart';
import 'package:app/features/playlists/playlist_invite_sheet.dart';
import 'package:app/features/playlists/playlist_members_page.dart';
import 'package:app/features/profile/profile_page.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/app_segmented_control.dart';
import 'package:app/shared/widgets/app_text_field.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The sheet *Invite friends* of a playlist (mini phase 5.16), with the frame of Figma "Music Room
// — Invite friends (playlist)" (`17:49856`), 390 wide and 978 high: the sheet starts 100 from the
// top and is 878 high; in it the choice *Editor* | *Viewer* (y 204), the sentence (272), the
// search box (336), five friends (404, 488, 572, 656, 740; 72 high) and, at the bottom, the line
// and the button *Add collaborators* (870).

const _id = 'p-invite';
final _now = DateTime.utc(2026, 10, 27, 12);

/// The friends of Figma (their names in the order of the list: the app sorts by name).
const _friends = [
  ('u-devon', 'Devon Vance'),
  ('u-elena', 'Elena Rostova'),
  ('u-julian', 'Julian K.'),
  ('u-marcus', 'Marcus'),
  ('u-sara', 'Sara Chen'),
];

Future<FakeAuthBackend> _open(
  WidgetTester tester, {
  List<(String, String)> friends = _friends,
  List<(String, String, String)> inside = const [],
  FakeAuthBackend? backend,
  Size size = const Size(390, 978),
  bool openSheet = true,
  String role = 'OWNER',
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final fake = backend ?? FakeAuthBackend();
  final me = '${fake.profile['id']}';
  fake
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken
    ..friendships = [
      for (var i = 0; i < friends.length; i++)
        friendshipRow(
          id: 'f-$i',
          senderId: me,
          senderName: 'Maya Lin',
          receiverId: friends[i].$1,
          receiverName: friends[i].$2,
        ),
    ]
    ..playlists = [
      samplePlaylist(
        id: _id,
        title: 'Late Night Synthesis',
        creator: me,
        creatorName: 'Maya Lin',
        isPublic: false,
        requiresLicense: true,
        myRole: role,
        members: 1 + inside.length,
        tracks: [samplePlaylistTrack()],
      ),
    ]
    ..playlistMembers = {
      _id: [
        samplePlaylistMember(
          id: 'row-me',
          user: me,
          userName: 'Maya Lin',
          role: 'OWNER',
        ),
        for (final (id, name, role) in inside)
          samplePlaylistMember(
            id: 'row-$id',
            user: id,
            userName: name,
            role: role,
          ),
      ],
    };
  await pumpApp(
    tester,
    location: '/playlists/$_id/members',
    adapter: fake.adapter,
    settleTime: const Duration(milliseconds: 100),
    overrides: [clockProvider.overrideWithValue(() => _now)],
  );
  if (openSheet) await _openSheet(tester);
  return fake;
}

Future<void> _openSheet(WidgetTester tester) async {
  await tester.tap(find.text('Invite a friend'));
  await tester.pumpAndSettle();
}

/// The button of the sheet (the page behind has the button *Invite a friend*).
Finder get _button => find.descendant(
  of: find.byType(PlaylistInviteHost),
  matching: find.byType(PrimaryButton),
);

Finder _row(String name) =>
    find.ancestor(of: find.text(name), matching: find.byType(InviteFriendRow));

Future<void> _choose(WidgetTester tester, List<String> names) async {
  for (final name in names) {
    await tester.tap(find.text(name));
    await tester.pump();
  }
}

Future<void> _add(WidgetTester tester) async {
  await tester.tap(_button);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pumpAndSettle();
}

bool _isChecked(WidgetTester tester, String name) => find
    .descendant(of: _row(name), matching: iconNamed('check_14.svg'))
    .evaluate()
    .isNotEmpty;

Future<ResponseBody> _serverIsOff(RequestOptions options) async {
  throw DioException.connectionError(
    requestOptions: options,
    reason: 'The server is off (a fake, for the test).',
  );
}

Rect _sheet(WidgetTester tester) => tester.getRect(
  find
      .ancestor(
        of: find.text('Invite friends'),
        matching: find.byType(Material),
      )
      .last,
);

void main() {
  setUpAll(loadAppFonts);

  group('the look (Figma 17:49856)', () {
    testWidgets('the sheet opens from Invite a friend, 100 from the top', (
      tester,
    ) async {
      await _open(tester);

      expect(find.byType(PlaylistInviteHost), findsOneWidget);
      expect(find.text('Invite friends'), findsOneWidget);
      expect(find.text('SALA DE MUSICA'), findsWidgets);
      final sheet = _sheet(tester);
      expect(sheet.top, 100);
      expect(sheet.height, 878);
      expect(sheet.width, 390);
    });

    testWidgets(
      'the choice Editor | Viewer: 20 from the sides, y 204, 350 x 48',
      (tester) async {
        await _open(tester);

        expect(
          tester.getRect(find.byType(AppSegmentedControl)),
          const Rect.fromLTWH(20, 204, 350, 48),
        );
        expect(find.text('Editor'), findsOneWidget);
        expect(find.text('Viewer'), findsOneWidget);
      },
    );

    testWidgets('Editor is open at first', (tester) async {
      await _open(tester);

      expect(
        decorationAround(tester, find.text('Editor')).color,
        AppColors.surfaceRaised,
      );
      expect(styleOf(tester, 'Editor').color, AppColors.accentCyan);
      expect(styleOf(tester, 'Viewer').color, AppColors.textSoft);
    });

    testWidgets(
      'the sentence: 20 under the choice, two lines, in the soft color',
      (tester) async {
        await _open(tester);

        const words =
            'Editors can add, remove and reorder tracks. Viewers can only listen.';
        final rect = tester.getRect(find.text(words));
        expect(rect.left, 20);
        expect(rect.top, 204 + 48 + 20);
        expect(rect.height, 44);
        expect(styleOf(tester, words).color, AppColors.textSoft);
      },
    );

    testWidgets('the search box: 20 under the sentence, 48 high', (
      tester,
    ) async {
      await _open(tester);

      expect(
        tester.getRect(find.byType(AppTextField)),
        const Rect.fromLTWH(20, 336, 350, 48),
      );
      expect(find.text('Search friends'), findsOneWidget);
    });

    testWidgets('the five friends: 72 high, 12 apart, from y 404', (
      tester,
    ) async {
      await _open(tester);

      final rows = find.byType(InviteFriendRow);
      expect(rows, findsNWidgets(5));
      for (var i = 0; i < 5; i++) {
        expect(
          tester.getRect(rows.at(i)),
          Rect.fromLTWH(20, 404 + i * 84, 350, 72),
          reason: 'row $i',
        );
      }
      expect(
        [for (final row in tester.widgetList<InviteFriendRow>(rows)) row.name],
        [for (final (_, name) in _friends) name],
      );
    });

    testWidgets('a sheet with little in it is 744 high at least', (
      tester,
    ) async {
      await _open(tester, friends: const []);

      final sheet = _sheet(tester);
      expect(sheet.height, 744);
      expect(sheet.bottom, 978);
    });

    testWidgets(
      'the five friends of Figma fit exactly: the list does not scroll',
      (tester) async {
        await _open(tester);

        await tester.drag(find.text('Devon Vance'), const Offset(0, -200));
        await tester.pump();

        expect(tester.getRect(_row('Devon Vance')).top, 404);
      },
    );

    testWidgets(
      'in a short window the list scrolls, and its end is 20 above the line of the button',
      (tester) async {
        await _open(tester, size: const Size(390, 700));

        await tester.drag(find.text('Devon Vance'), const Offset(0, -1000));
        await tester.pumpAndSettle();

        // The footer starts 8 above its line (Figma: the sticky action).
        final footerTop =
            tester.getRect(find.text('Select the friends to add.')).top - 8;
        expect(tester.getRect(_row('Sara Chen')).bottom, footerTop - 20);
      },
    );

    testWidgets(
      'at the bottom: the line and the button, pale while nobody is chosen',
      (tester) async {
        await _open(tester);

        expect(find.text('Select the friends to add.'), findsOneWidget);
        expect(find.text('Add collaborators'), findsOneWidget);
        final button = tester.getRect(_button);
        expect(button, const Rect.fromLTWH(20, 870, 350, 52));
        expect(tester.widget<PrimaryButton>(_button).onPressed, isNull);
      },
    );

    testWidgets(
      'three chosen: 3 selected and Add collaborators (3), as in Figma',
      (tester) async {
        await _open(tester);

        await _choose(tester, ['Julian K.', 'Sara Chen', 'Devon Vance']);

        expect(find.text('3 selected'), findsOneWidget);
        expect(find.text('Add collaborators (3)'), findsOneWidget);
        expect(tester.getRect(find.text('3 selected')).top, 840);
        expect(_isChecked(tester, 'Julian K.'), isTrue);
        expect(_isChecked(tester, 'Marcus'), isFalse);
      },
    );
  });

  group('the role', () {
    testWidgets('a tap on Viewer opens it, a tap on Editor opens that again', (
      tester,
    ) async {
      await _open(tester);

      await tester.tap(find.text('Viewer'));
      await tester.pump();
      expect(
        decorationAround(tester, find.text('Viewer')).color,
        AppColors.surfaceRaised,
      );
      expect(styleOf(tester, 'Viewer').color, AppColors.accentCyan);
      expect(styleOf(tester, 'Editor').color, AppColors.textSoft);

      await tester.tap(find.text('Editor'));
      await tester.pump();
      expect(styleOf(tester, 'Editor').color, AppColors.accentCyan);
    });

    testWidgets('Editor is sent as EDITOR', (tester) async {
      final backend = await _open(tester);
      await _choose(tester, ['Sara Chen']);

      await _add(tester);

      expect(backend.invitedMembers, [
        {'user_id': 'u-sara', 'role': 'EDITOR', 'playlist': _id},
      ]);
    });

    testWidgets('Viewer is sent as VIEWER, for every friend that is chosen', (
      tester,
    ) async {
      final backend = await _open(tester);
      await tester.tap(find.text('Viewer'));
      await _choose(tester, ['Sara Chen', 'Marcus']);

      await _add(tester);

      expect(backend.invitedMembers, [
        {'user_id': 'u-sara', 'role': 'VIEWER', 'playlist': _id},
        {'user_id': 'u-marcus', 'role': 'VIEWER', 'playlist': _id},
      ]);
    });

    testWidgets('the choices stay when the role changes', (tester) async {
      await _open(tester);
      await _choose(tester, ['Sara Chen']);

      await tester.tap(find.text('Viewer'));
      await tester.pump();

      expect(find.text('1 selected'), findsOneWidget);
      expect(_isChecked(tester, 'Sara Chen'), isTrue);
    });
  });

  group('the friends', () {
    testWidgets('a second tap takes the choice back', (tester) async {
      await _open(tester);

      await _choose(tester, ['Sara Chen', 'Sara Chen']);

      expect(_isChecked(tester, 'Sara Chen'), isFalse);
      expect(find.text('Select the friends to add.'), findsOneWidget);
    });

    testWidgets('a friend who is in the playlist already is not in the list', (
      tester,
    ) async {
      await _open(
        tester,
        inside: const [
          ('u-sara', 'Sara Chen', 'EDITOR'),
          ('u-devon', 'Devon Vance', 'VIEWER'),
        ],
      );

      expect(find.byType(InviteFriendRow), findsNWidgets(3));
      expect(
        find.descendant(
          of: find.byType(PlaylistInviteHost),
          matching: find.text('Sara Chen'),
        ),
        findsNothing,
      );
      expect(_row('Marcus'), findsOneWidget);
    });

    testWidgets('all the friends are in: Everybody is in', (tester) async {
      await _open(
        tester,
        friends: const [('u-sara', 'Sara Chen')],
        inside: const [('u-sara', 'Sara Chen', 'EDITOR')],
      );

      expect(find.text('Everybody is in'), findsOneWidget);
      expect(
        find.text('All your friends are in this playlist already.'),
        findsOneWidget,
      );
      expect(find.byType(InviteFriendRow), findsNothing);
    });

    testWidgets('no friend at all: No friends yet', (tester) async {
      await _open(tester, friends: const []);

      expect(find.text('No friends yet'), findsOneWidget);
      expect(
        find.text('Add friends in the Friends tab, then invite them here.'),
        findsOneWidget,
      );
      expect(find.text('Everybody is in'), findsNothing);
    });

    testWidgets(
      'the search hides rows, and a friend that was chosen stays chosen',
      (tester) async {
        await _open(tester);
        await _choose(tester, ['Sara Chen']);

        await tester.enterText(find.byType(TextField), 'mar');
        await tester.pump();

        expect(find.byType(InviteFriendRow), findsOneWidget);
        expect(find.text('Marcus'), findsOneWidget);
        expect(find.text('1 selected'), findsOneWidget);

        await tester.enterText(find.byType(TextField), '');
        await tester.pump();
        expect(_isChecked(tester, 'Sara Chen'), isTrue);
      },
    );

    testWidgets('a search that finds nobody says so', (tester) async {
      await _open(tester);

      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pump();

      expect(find.text('No friends found'), findsOneWidget);
      expect(find.text('Everybody is in'), findsNothing);
    });

    testWidgets('while the friends load: a spinner, no row', (tester) async {
      final handle = tester.ensureSemantics();
      final gate = Completer<ResponseBody>();
      final backend = FakeAuthBackend()
        ..friendshipsAnswer = (options) => gate.future;
      await _open(tester, backend: backend, openSheet: false);

      await tester.tap(find.text('Invite a friend'));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.bySemanticsLabel('Loading friends'), findsOneWidget);
      expect(find.byType(InviteFriendRow), findsNothing);
      gate.complete(jsonAnswer('[]', 200));
      await tester.pumpAndSettle();
      handle.dispose();
    });

    testWidgets('friends that cannot be loaded: a banner with Try again', (
      tester,
    ) async {
      final backend = FakeAuthBackend()..friendshipsAnswer = _serverIsOff;
      await _open(tester, backend: backend);

      expect(find.text('Try again'), findsOneWidget);
      expect(find.byType(InviteFriendRow), findsNothing);

      backend.friendshipsAnswer = null;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.byType(InviteFriendRow), findsNWidgets(5));
    });
  });

  group('Add collaborators', () {
    testWidgets(
      'one call for each friend, in the order of the taps; the sheet closes',
      (tester) async {
        final backend = await _open(tester);
        await _choose(tester, ['Sara Chen', 'Devon Vance']);

        await _add(tester);

        expect(backend.invitedMembers.map((body) => body['user_id']), [
          'u-sara',
          'u-devon',
        ]);
        expect(find.byType(PlaylistInviteHost), findsNothing);
        expect(find.byType(PlaylistMembersPage), findsOneWidget);
      },
    );

    testWidgets(
      'the people show on the page behind: the new ones, in order, and the count',
      (tester) async {
        await _open(tester);
        await _choose(tester, ['Sara Chen', 'Devon Vance']);

        await _add(tester);

        expect(find.text('3 MEMBERS'), findsOneWidget);
        final names = [
          for (final row in tester.widgetList<MemberRow>(
            find.byType(MemberRow),
          ))
            row.name,
        ];
        expect(names, ['Maya Lin (You)', 'Sara Chen', 'Devon Vance']);
        expect(find.text('Added 2 collaborators.'), findsOneWidget);
      },
    );

    testWidgets('one friend: Added 1 collaborator.', (tester) async {
      await _open(tester);
      await _choose(tester, ['Marcus']);

      await _add(tester);

      expect(find.text('Added 1 collaborator.'), findsOneWidget);
      expect(find.text('2 MEMBERS'), findsOneWidget);
    });

    testWidgets(
      'while the calls are on their way: a spinner, nothing works, a second tap sends nothing',
      (tester) async {
        final gate = Completer<void>();
        final backend = FakeAuthBackend()
          ..inviteMemberAnswer = (options) async {
            await gate.future;
            return jsonAnswer('{"message": "ok"}', 200);
          };
        await _open(tester, backend: backend);
        await _choose(tester, ['Sara Chen']);

        await tester.tap(_button);
        await tester.pump(const Duration(milliseconds: 100));
        await tester.tap(_button, warnIfMissed: false);
        await tester.tap(find.text('Marcus'));
        await tester.tap(find.text('Viewer'));
        await tester.pump();

        expect(tester.widget<PrimaryButton>(_button).isLoading, isTrue);
        expect(backend.invitedMembers, hasLength(1));
        expect(_isChecked(tester, 'Marcus'), isFalse);
        expect(styleOf(tester, 'Editor').color, AppColors.accentCyan);
        gate.complete();
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'the sheet cannot be closed with the dimmed page while the calls are on their way',
      (tester) async {
        final gate = Completer<void>();
        final backend = FakeAuthBackend()
          ..inviteMemberAnswer = (options) async {
            await gate.future;
            return jsonAnswer('{"message": "ok"}', 200);
          };
        await _open(tester, backend: backend);
        await _choose(tester, ['Sara Chen']);
        await tester.tap(_button);
        await tester.pump(const Duration(milliseconds: 100));

        await tester.tapAt(const Offset(195, 40));
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.byType(PlaylistInviteHost), findsOneWidget);
        gate.complete();
        await tester.pumpAndSettle();
        expect(find.byType(PlaylistInviteHost), findsNothing);
      },
    );

    testWidgets(
      'the sheet can be closed with the dimmed page when nothing is sent',
      (tester) async {
        final backend = await _open(tester);
        await _choose(tester, ['Sara Chen']);

        await tester.tapAt(const Offset(195, 40));
        await tester.pumpAndSettle();

        expect(find.byType(PlaylistInviteHost), findsNothing);
        expect(backend.invitedMembers, isEmpty);
        expect(find.byType(AppBanner), findsNothing);
        expect(find.text('2 MEMBERS'), findsNothing);
      },
    );

    testWidgets(
      'a refusal: the sentence of the backend in a red banner, the sheet stays, the choices stay',
      (tester) async {
        final backend = FakeAuthBackend()
          ..inviteMemberAnswer = (options) async => jsonAnswer(
            '{"error": "Only the playlist creator can invite members."}',
            403,
          );
        await _open(tester, backend: backend);
        await _choose(tester, ['Sara Chen']);

        await _add(tester);

        expect(find.byType(PlaylistInviteHost), findsOneWidget);
        final banner = tester.widget<AppBanner>(find.byType(AppBanner));
        expect(banner.kind, AppBannerKind.error);
        expect(banner.message, 'Only the playlist creator can invite members.');
        expect(_isChecked(tester, 'Sara Chen'), isTrue);
        expect(find.text('Add collaborators (1)'), findsOneWidget);
        expect(tester.widget<PrimaryButton>(_button).isLoading, isFalse);
      },
    );

    testWidgets(
      'a server that is off: the banner, and the button can be pressed again',
      (tester) async {
        final backend = FakeAuthBackend()..inviteMemberAnswer = _serverIsOff;
        await _open(tester, backend: backend);
        await _choose(tester, ['Sara Chen']);
        await _add(tester);
        expect(find.byType(AppBanner), findsOneWidget);

        backend.inviteMemberAnswer = null;
        await _add(tester);

        expect(find.byType(PlaylistInviteHost), findsNothing);
        expect(find.text('Added 1 collaborator.'), findsOneWidget);
      },
    );

    testWidgets('a new choice takes the banner away', (tester) async {
      final backend = FakeAuthBackend()..inviteMemberAnswer = _serverIsOff;
      await _open(tester, backend: backend);
      await _choose(tester, ['Sara Chen']);
      await _add(tester);

      await tester.tap(find.text('Marcus'));
      await tester.pump();

      expect(find.byType(AppBanner), findsNothing);
    });

    testWidgets('a new role takes the banner away', (tester) async {
      final backend = FakeAuthBackend()..inviteMemberAnswer = _serverIsOff;
      await _open(tester, backend: backend);
      await _choose(tester, ['Sara Chen']);
      await _add(tester);

      await tester.tap(find.text('Viewer'));
      await tester.pump();

      expect(find.byType(AppBanner), findsNothing);
    });

    testWidgets(
      'a friend who was added before the problem leaves the list and the count',
      (tester) async {
        final backend = FakeAuthBackend();
        var calls = 0;
        backend.inviteMemberAnswer = (options) async {
          calls++;
          if (calls > 1) return _serverIsOff(options);
          // Sara is in the playlist now.
          backend.playlistMembers = {
            _id: [
              ...backend.playlistMembers[_id]!,
              samplePlaylistMember(
                id: 'row-u-sara',
                user: 'u-sara',
                userName: 'Sara Chen',
                role: 'EDITOR',
              ),
            ],
          };
          return jsonAnswer(
            '{"message": "Sara Chen added to playlist with role EDITOR."}',
            200,
          );
        };
        await _open(tester, backend: backend);
        await _choose(tester, ['Sara Chen', 'Marcus']);

        await _add(tester);

        expect(find.byType(PlaylistInviteHost), findsOneWidget);
        expect(find.byType(AppBanner), findsOneWidget);
        // Sara is in the playlist now: she is not in the list, and only Marcus is chosen.
        expect(_row('Sara Chen'), findsNothing);
        expect(_row('Marcus'), findsOneWidget);
        expect(find.text('1 selected'), findsOneWidget);
        expect(find.text('Add collaborators (1)'), findsOneWidget);
        expect(_isChecked(tester, 'Marcus'), isTrue);
      },
    );
  });

  group('the way out', () {
    testWidgets(
      'the profile button closes the sheet and goes to the Profile tab',
      (tester) async {
        await _open(tester);

        await tester.tap(find.byTooltip('Profile').last);
        await tester.pumpAndSettle();

        expect(find.byType(ProfilePage), findsOneWidget);
      },
    );

    testWidgets('the arrow closes the sheet and adds nobody', (tester) async {
      final backend = await _open(tester);

      await tester.tap(find.byTooltip('Back').last);
      await tester.pumpAndSettle();

      expect(find.byType(PlaylistInviteHost), findsNothing);
      expect(backend.invitedMembers, isEmpty);
    });
  });
}
