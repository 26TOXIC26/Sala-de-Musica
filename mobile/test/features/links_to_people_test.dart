import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/features/devices/delegate_row.dart';
import 'package:app/features/devices/device_card.dart';
import 'package:app/features/playlists/editor_track_row.dart';
import 'package:app/features/playlists/member_row.dart';
import 'package:app/shared/widgets/app_avatar.dart';
import 'package:app/shared/widgets/profile_link.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../helpers/fake_auth_backend.dart';
import '../helpers/load_fonts.dart';
import '../helpers/pump_app.dart';

// The names and the pictures of the members of a playlist, of the person who added a song, of the
// friends who control a device and of the owner of a shared device are links to their profile
// (mini phase 8.6). The whole app and a fake backend are used.

FakeAuthBackend _backend() {
  return FakeAuthBackend()
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken;
}

Future<GoRouter> _open(
  WidgetTester tester,
  FakeAuthBackend backend,
  String location,
) async {
  tester.view.physicalSize = const Size(390, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  return pumpApp(
    tester,
    location: location,
    adapter: backend.adapter,
    settleTime: const Duration(milliseconds: 200),
  );
}

String _where(GoRouter router) {
  return router.routerDelegate.currentConfiguration.last.matchedLocation;
}

void main() {
  setUpAll(loadAppFonts);

  group('the members and the songs of a playlist (mini phase 8.6)', () {
    const seed = 'bc1cc07a-3f31-418b-8019-ea0094138a6c';
    const bob = 'f6b3ed2d-f61d-49e6-876f-12e40ce11556';

    testWidgets('the members: the picture and the name open the profile, and '
        'the user opens the Profile tab', (tester) async {
      final backend = _backend()
        ..playlistMembers = {
          seed: [
            samplePlaylistMember(avatar: 'https://example.com/bob.png'),
            samplePlaylistMember(
              id: 'm-2',
              user: '68b53d36-6477-48ac-b1c1-5bd535e9d10d',
              userName: 'Alice Wonder',
              role: 'EDITOR',
            ),
          ],
        };
      final router = await _open(
        tester,
        backend,
        AppRoutes.playlistMembersFor(seed),
      );
      final rows = find.byType(MemberRow);
      expect(rows, findsNWidgets(2));
      final bobRow = rows.first;

      // The picture of Bob comes from the backend, and opens his profile.
      final avatar = find.descendant(
        of: bobRow,
        matching: find.byType(AppAvatar),
      );
      expect(
        (tester.widget<AppAvatar>(avatar).image! as NetworkImage).url,
        'https://example.com/bob.png',
      );
      await tester.tap(avatar);
      await tester.pumpAndSettle();
      expect(_where(router), '/profile/$bob');
      router.pop();
      await tester.pumpAndSettle();

      // The name does the same.
      await tester.tap(
        find.descendant(of: bobRow, matching: find.text('Bob Dylan')),
      );
      await tester.pumpAndSettle();
      expect(_where(router), '/profile/$bob');
      router.pop();
      await tester.pumpAndSettle();

      // The row of the user opens the Profile tab.
      await tester.tap(find.text('Alice Wonder (You)'));
      await tester.pumpAndSettle();
      expect(_where(router), AppRoutes.profile);
    });

    testWidgets('a song: Added by, and the name of the person is a link', (
      tester,
    ) async {
      final router = await _open(
        tester,
        _backend(),
        AppRoutes.playlistEditorFor(seed),
      );

      final line = find.descendant(
        of: find.byType(EditorTrackRow).first,
        matching: find.text('Added by Bob Dylan'),
      );
      expect(line, findsOneWidget);
      final text = tester.widget<Text>(line);
      final spans = (text.textSpan! as TextSpan).children!.cast<TextSpan>();
      expect(spans.map((span) => span.text), ['Added by ', 'Bob Dylan']);

      await tester.tap(line);
      await tester.pumpAndSettle();

      expect(_where(router), '/profile/$bob');
    });

    testWidgets('a song that was added a minute ago keeps its time in the same '
        'line, in green', (tester) async {
      final backend = _backend()
        ..playlists = [
          samplePlaylist(
            tracks: [
              samplePlaylistTrack(
                addedAt: DateTime.now()
                    .toUtc()
                    .subtract(const Duration(minutes: 2))
                    .toIso8601String(),
              ),
            ],
          ),
        ];
      await _open(tester, backend, AppRoutes.playlistEditorFor(seed));

      final line = find.text('Added by Bob Dylan 2m ago');
      expect(line, findsOneWidget);
      final root = tester.widget<Text>(line).textSpan! as TextSpan;
      expect(root.style!.color, AppColors.statusSuccess);
      final spans = root.children!.cast<TextSpan>();
      expect(spans.map((span) => span.text), [
        'Added by ',
        'Bob Dylan',
        ' 2m ago',
      ]);
    });

    testWidgets('a song of the user says Added by You, and it is not a link', (
      tester,
    ) async {
      final backend = _backend()
        ..playlists = [
          samplePlaylist(
            tracks: [
              samplePlaylistTrack(
                addedBy: '68b53d36-6477-48ac-b1c1-5bd535e9d10d',
                addedByName: 'Alice Wonder',
              ),
            ],
          ),
        ];
      final router = await _open(
        tester,
        backend,
        AppRoutes.playlistEditorFor(seed),
      );

      final line = find.text('Added by You');
      expect(line, findsOneWidget);
      expect(tester.widget<Text>(line).textSpan, isNull);
      expect(
        find.descendant(
          of: find.byType(EditorTrackRow).first,
          matching: find.byType(ProfileLink),
        ),
        findsNothing,
      );

      await tester.tap(line);
      await tester.pumpAndSettle();
      expect(_where(router), AppRoutes.playlistEditorFor(seed));
    });
  });

  group('the devices (mini phase 8.6)', () {
    testWidgets('a friend who controls my device: the picture and the name '
        'open their profile', (tester) async {
      final backend = _backend()
        ..devices = [
          deviceRow(
            id: 'd-1',
            name: 'Pixel 8',
            delegations: [
              delegationRow(
                'u-fay',
                'Fay Friend',
                'FULL',
                avatar: 'https://example.com/fay.png',
              ),
            ],
          ),
        ];
      final router = await _open(tester, backend, AppRoutes.devices);
      final row = find.byType(DelegateRow);
      final avatar = find.descendant(of: row, matching: find.byType(AppAvatar));

      expect(
        (tester.widget<AppAvatar>(avatar).image! as NetworkImage).url,
        'https://example.com/fay.png',
      );
      await tester.tap(avatar);
      await tester.pumpAndSettle();
      expect(_where(router), '/profile/u-fay');
      router.pop();
      await tester.pumpAndSettle();

      final name = find.descendant(
        of: row,
        matching: find.textContaining('Fay Friend'),
      );
      // The name is cyan (a link), the space and (Delegated) are not.
      final pieces =
          ((tester.widget<Text>(name).textSpan! as TextSpan).children!)
              .cast<TextSpan>();
      expect(pieces.map((span) => span.text), [
        'Fay Friend',
        ' ',
        '(Delegated)',
      ]);
      expect(pieces.first.style!.color, AppColors.accentCyan);
      expect(pieces.last.style!.color, isNot(AppColors.accentCyan));
      expect(
        tester.widget<Text>(name).textSpan!.toPlainText(),
        'Fay Friend (Delegated)',
      );
      await tester.tap(name);
      await tester.pumpAndSettle();
      expect(_where(router), '/profile/u-fay');
    });

    testWidgets('a device that a friend shared with me: the owner is a link', (
      tester,
    ) async {
      final backend = _backend()
        ..sharedDevices = [
          sharedDeviceRow(id: 'd-s', name: 'Bob phone', online: true),
        ];
      final router = await _open(tester, backend, AppRoutes.devices);
      final card = find
          .ancestor(
            of: find.text('Bob phone'),
            matching: find.byType(DeviceCard),
          )
          .first;

      final line = find.descendant(
        of: card,
        matching: find.textContaining('Bob Dylan ·'),
      );
      expect(line, findsOneWidget);
      final spans = (tester.widget<Text>(line).textSpan! as TextSpan).children!
          .cast<TextSpan>();
      expect(spans.first.text, 'Bob Dylan');
      expect(spans.first.style!.color, isNot(const Color(0xFFBBC6CA)));

      await tester.tap(line);
      await tester.pumpAndSettle();

      expect(_where(router), '/profile/u-bob');
    });
  });
}
