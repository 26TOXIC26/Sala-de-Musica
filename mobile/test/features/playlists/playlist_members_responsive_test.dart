import 'package:app/app/theme/app_layout.dart';
import 'package:app/core/clock/clock.dart';
import 'package:app/features/playlists/member_row.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/app_top_bar.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The Members page of a playlist on every size of window (bonus VI.1). It is outside of the
// tabs (no side bar). A phone keeps the Figma frame (see `playlist_members_page_test.dart`);
// a tablet keeps the same column, 600 wide in the middle; a big window puts the playlist on
// the left and the people on the right, in one scroll view.

const _id = 'p-members-wide';
final _now = DateTime.utc(2026, 10, 27, 12);

Future<FakeAuthBackend> _open(
  WidgetTester tester,
  Size window, {
  FakeAuthBackend? backend,
}) async {
  final fake = backend ?? FakeAuthBackend();
  final me = '${fake.profile['id']}';
  fake
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken
    ..playlists = [
      samplePlaylist(
        id: _id,
        title: 'Late Night Synthesis',
        creator: me,
        creatorName: 'Maya Lin',
        isPublic: false,
        requiresLicense: true,
        myRole: 'OWNER',
        members: 5,
      ),
    ]
    ..playlistMembers = {
      _id: [
        samplePlaylistMember(id: 'r1', user: me, userName: 'Maya Lin'),
        samplePlaylistMember(
          id: 'r2',
          user: 'u-sara',
          userName: 'Sara Chen',
          role: 'EDITOR',
        ),
        samplePlaylistMember(
          id: 'r3',
          user: 'u-julian',
          userName: 'Julian K.',
          role: 'EDITOR',
        ),
        samplePlaylistMember(
          id: 'r4',
          user: 'u-devon',
          userName: 'Devon Vance',
          role: 'VIEWER',
        ),
        samplePlaylistMember(
          id: 'r5',
          user: 'u-elena',
          userName: 'Elena Rostova',
          role: 'VIEWER',
        ),
      ],
    };
  await pumpApp(
    tester,
    location: '/playlists/$_id/members',
    adapter: fake.adapter,
    window: window,
    settleTime: const Duration(milliseconds: 100),
    overrides: [clockProvider.overrideWithValue(() => _now)],
  );
  return fake;
}

Future<ResponseBody> _serverIsOff(RequestOptions options) async {
  throw DioException.connectionError(
    requestOptions: options,
    reason: 'The server is off (a fake, for the test).',
  );
}

Rect _rect(WidgetTester tester, Finder finder) => tester.getRect(finder);

/// The summary card at the top: the nearest box with a color around the title.
Finder get _summary => find
    .ancestor(
      of: find.text('Late Night Synthesis'),
      matching: find.byType(DecoratedBox),
    )
    .first;

Finder _rowOf(String name) => find.ancestor(
  of: find.textContaining(name),
  matching: find.byType(MemberRow),
);

/// The back button of the top bar.
Finder get _back => find.descendant(
  of: find.byType(AppTopBar),
  matching: iconNamed('chevron_left.svg'),
);

void main() {
  setUpAll(loadAppFonts);

  testWidgets('a tablet held upright (768 x 1024): one column of 600 in the '
      'middle, the top bar lined up with it', (tester) async {
    await _open(tester, const Size(768, 1024));

    expect(tester.takeException(), isNull);
    final side = AppLayout.sideInset(768, maxWidth: 600);
    expect(side, 84);
    final card = _rect(tester, _summary);
    expect(card.left, side);
    expect(card.width, 600);
    final invite = _rect(tester, find.byType(PrimaryButton));
    expect(invite.left, side);
    expect(invite.width, 600);
    final row = _rect(tester, _rowOf('Sara Chen'));
    expect(row.left, side);
    expect(row.width, 600);
    // The back button stands at the edge of the column (its 44 x 44 place).
    expect(_rect(tester, _back).center.dx, side + 22);
  });

  testWidgets('a big tablet (1024 x 768): the playlist on the left (360), the '
      'people on the right, from the same top', (tester) async {
    await _open(tester, const Size(1024, 768));

    expect(tester.takeException(), isNull);
    final side = AppLayout.sideInset(1024, maxWidth: 1040);
    final card = _rect(tester, _summary);
    expect(card.left, side);
    expect(card.width, 360);
    final invite = _rect(tester, find.byType(PrimaryButton));
    expect(invite.left, side);
    expect(invite.width, 360);
    expect(invite.top, card.bottom + 24);
    final label = _rect(tester, find.text('5 MEMBERS'));
    expect(label.left, side + 360 + AppLayout.columnGap);
    expect(label.top, card.top);
    final row = _rect(tester, _rowOf('Maya Lin'));
    expect(row.left, side + 360 + AppLayout.columnGap);
    expect(row.right, 1024 - side);
    expect(row.top, label.bottom + 24);
  });

  testWidgets('a computer (1440 x 900): the two columns are 1040 wide '
      'together, in the middle', (tester) async {
    await _open(tester, const Size(1440, 900));

    expect(tester.takeException(), isNull);
    const side = (1440 - 1040) / 2;
    expect(_rect(tester, _summary).left, side);
    expect(_rect(tester, _rowOf('Sara Chen')).right, 1440 - side);
    expect(_rect(tester, _back).center.dx, side + 22);
  });

  testWidgets('a big screen (1920 x 1080): the same 1040, in the middle', (
    tester,
  ) async {
    await _open(tester, const Size(1920, 1080));

    expect(tester.takeException(), isNull);
    const side = (1920 - 1040) / 2;
    expect(_rect(tester, _summary).left, side);
    expect(_rect(tester, _rowOf('Elena Rostova')).right, 1920 - side);
  });

  testWidgets('a phone held sideways (844 x 390): the two columns scroll '
      'together, without any overflow', (tester) async {
    await _open(tester, const Size(844, 390));

    expect(tester.takeException(), isNull);
    final card = _rect(tester, _summary);
    expect(card.width, 360);
    expect(_rect(tester, find.text('5 MEMBERS')).top, card.top);

    await tester.drag(find.text('5 MEMBERS'), const Offset(0, -1000));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    // The page went up as one: the card and the people together.
    expect(_rect(tester, _summary).top, lessThan(card.top));
    expect(_rect(tester, _rowOf('Elena Rostova')).bottom, lessThan(390));
  });

  testWidgets('the menu of a person opens under the row, at its right edge, '
      'in the right column', (tester) async {
    await _open(tester, const Size(1440, 900));

    await tester.tap(
      find.descendant(
        of: _rowOf('Sara Chen'),
        matching: iconNamed('ellipsis_16.svg'),
      ),
    );
    await tester.pumpAndSettle();

    final menu = _rect(tester, find.text('Make viewer'));
    final row = _rect(tester, _rowOf('Sara Chen'));
    expect(menu.top, greaterThan(row.top + 76));
    expect(menu.right, lessThan(row.right));
    expect(menu.left, greaterThan(row.right - 236));
  });

  testWidgets('a problem shows under the button, in the left column', (
    tester,
  ) async {
    final backend = FakeAuthBackend()..changeRoleAnswer = _serverIsOff;
    await _open(tester, const Size(1024, 768), backend: backend);
    await tester.tap(
      find.descendant(
        of: _rowOf('Sara Chen'),
        matching: iconNamed('ellipsis_16.svg'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Make viewer'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();

    final banner = _rect(tester, find.byType(AppBanner));
    final invite = _rect(tester, find.byType(PrimaryButton));
    expect(banner.left, invite.left);
    expect(banner.width, invite.width);
    expect(banner.top, invite.bottom + 24);
    // The people did not move.
    expect(
      _rect(tester, find.text('5 MEMBERS')).top,
      _rect(tester, _summary).top,
    );
  });

  testWidgets('a small phone (320 x 568) keeps the Figma frame', (
    tester,
  ) async {
    await _open(tester, const Size(320, 568));

    expect(tester.takeException(), isNull);
    final card = _rect(tester, _summary);
    expect(card.left, 20);
    expect(card.width, 280);
    expect(card.top, 84);
    expect(_rect(tester, find.byType(PrimaryButton)).width, 280);
    expect(_rect(tester, _back).center.dx, 20 + 22);
  });
}
