import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_layout.dart';
import 'package:app/features/events/events_page.dart';
import 'package:app/features/events/invite_friend_row.dart';
import 'package:app/features/events/invite_friends_sheet.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The sheet Invite friends on every size of window (bonus VI.1). `showAppBottomSheet`
// shows it as the bottom sheet of Figma on a phone, at most AppLayout.sheetMaxWidth
// wide on a tablet held upright, as a sheet where everything scrolls on a phone held
// sideways, and as a window in the middle of a big screen (at most
// AppLayout.dialogMaxWidth wide). The list, the search box and Send invites follow.

class _Sheet {
  _Sheet(this.backend);

  final FakeAuthBackend backend;

  /// What the sheet closed with, once it is closed.
  int? invited;
}

/// Opens the Events tab in a window of [size], then the sheet over it (the live room
/// opens it the same way). The user has two friends: Bob and Dina.
Future<_Sheet> _open(WidgetTester tester, Size size) async {
  final backend = FakeAuthBackend()
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken;
  await pumpApp(
    tester,
    location: AppRoutes.events,
    adapter: backend.adapter,
    window: size,
    settleTime: const Duration(milliseconds: 100),
  );
  final sheet = _Sheet(backend);
  showInviteFriendsSheet(
    tester.element(find.byType(EventsPage)),
    // The seed event of the fake backend, made by the user.
    eventId: sampleEvent()['id']! as String,
    isPrivate: true,
  ).then((value) => sheet.invited = value);
  await tester.pumpAndSettle();
  return sheet;
}

Rect _rect(WidgetTester tester, Finder finder) => tester.getRect(finder);

Finder get _host => find.byType(InviteFriendsHost);
// The button of the sheet. (The Events page under the sheet has its own PrimaryButton, *Create
// Room*.)
Finder get _send =>
    find.descendant(of: _host, matching: find.byType(PrimaryButton));

void main() {
  setUpAll(loadAppFonts);

  testWidgets('a phone (320 x 568): the bottom sheet of Figma, as wide as the '
      'screen', (tester) async {
    await _open(tester, const Size(320, 568));

    expect(find.byType(Dialog), findsNothing);
    expect(_rect(tester, _host).width, 320);
    expect(_rect(tester, find.byType(InviteFriendRow).first).width, 280);
    expect(_rect(tester, _send).bottom, lessThanOrEqualTo(568));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a tablet held upright (768 x 1024): a bottom sheet of at most '
      'AppLayout.sheetMaxWidth, in the middle', (tester) async {
    await _open(tester, const Size(768, 1024));

    expect(find.byType(Dialog), findsNothing);
    final sheet = _rect(tester, _host);
    expect(sheet.width, AppLayout.sheetMaxWidth);
    expect(sheet.center.dx, 384);
    expect(sheet.bottom, 1024);
    expect(
      _rect(tester, find.byType(InviteFriendRow).first).width,
      AppLayout.sheetMaxWidth - 40,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a computer (1440 x 900): a window in the middle, at most '
      'AppLayout.dialogMaxWidth wide, closed by a cross', (tester) async {
    await _open(tester, const Size(1440, 900));

    expect(find.byType(Dialog), findsOneWidget);
    final sheet = _rect(tester, _host);
    expect(sheet.width, AppLayout.dialogMaxWidth);
    expect(sheet.center.dx, 720);
    expect(sheet.top, greaterThan(0));
    expect(sheet.bottom, lessThan(900));
    expect(
      _rect(tester, _send).width,
      AppLayout.dialogMaxWidth - 40,
      reason: 'Send invites is as wide as the list, not as the screen',
    );
    expect(iconNamed('x_16.svg'), findsOneWidget);

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(_host, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('in the window of a computer the user chooses a friend and sends '
      'the invitation', (tester) async {
    final sheet = await _open(tester, const Size(1440, 900));

    await tester.tap(find.text('Bob Dylan'));
    await tester.pump();
    await tester.tap(find.text('Send invites (1)'));
    await tester.pumpAndSettle();

    expect(sheet.backend.invites, hasLength(1));
    expect(sheet.invited, 1);
    expect(_host, findsNothing);
  });

  testWidgets('a phone held sideways (844 x 390): everything scrolls, and Send '
      'invites can be reached', (tester) async {
    await _open(tester, const Size(844, 390));

    expect(find.byType(Dialog), findsNothing);
    expect(_rect(tester, _host).width, AppLayout.sheetMaxWidth);
    await tester.drag(find.text('Bob Dylan'), const Offset(0, -2000));
    await tester.pumpAndSettle();
    final send = _rect(tester, _send);
    expect(send.top, greaterThan(0));
    expect(send.bottom, lessThan(390));
    expect(tester.takeException(), isNull);
  });
}
