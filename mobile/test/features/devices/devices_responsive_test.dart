import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_layout.dart';
import 'package:app/core/clock/clock.dart';
import 'package:app/features/devices/device_card.dart';
import 'package:app/features/profile/my_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The devices page on every size of window (bonus VI.1): a phone keeps Figma; a wide
// window has a content column in the middle (at most 1240) with the cards of each list
// in columns, and the arrow and the picture of the top bar at its edges; a phone held
// sideways keeps clear of its notches.

final _now = DateTime.utc(2026, 10, 28, 12);

/// 3 devices of the user (this device is added by the registration: 4 cards) and one
/// device of a friend.
FakeAuthBackend _backend({bool friendsDevices = true}) {
  return FakeAuthBackend()
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken
    ..devices = [
      deviceRow(
        id: 'd-sonos',
        name: 'Living Room Sonos Arc',
        online: true,
        lastSeen: '2026-10-28T11:59:50Z',
        delegations: [delegationRow('u-bob', 'Bob Dylan', 'FULL')],
      ),
      deviceRow(
        id: 'd-studio',
        name: 'Studio Monitors',
        online: true,
        lastSeen: '2026-10-28T11:59:40Z',
      ),
      deviceRow(
        id: 'd-kitchen',
        name: 'Kitchen HomePod',
        lastSeen: '2026-10-25T12:00:00Z',
      ),
    ]
    ..sharedDevices = [
      if (friendsDevices) sharedDeviceRow(id: 's-1', name: 'Bob’s Turntable'),
    ];
}

Future<void> _open(
  WidgetTester tester,
  Size window, {
  bool friendsDevices = true,
}) async {
  await pumpApp(
    tester,
    location: AppRoutes.devices,
    signedIn: true,
    adapter: _backend(friendsDevices: friendsDevices).adapter,
    overrides: [clockProvider.overrideWithValue(() => _now)],
    window: window,
  );
}

/// The cards of the devices of the user (not the ones of the friends).
Finder get _myCards => find.byWidgetPredicate(
  (widget) => widget is DeviceCard && widget.owner == null,
);

/// The lefts of the cards found by [cards], each one once, from left to right.
List<double> _columns(WidgetTester tester, Finder cards) {
  return {
    for (final element in cards.evaluate())
      tester.getTopLeft(find.byWidget(element.widget)).dx,
  }.toList()..sort();
}

void main() {
  setUpAll(loadAppFonts);

  for (final (window, columns) in [
    (const Size(768, 1024), 2),
    (const Size(844, 390), 2),
    (const Size(1024, 768), 2),
    (const Size(1440, 900), 3),
    (const Size(1920, 1080), 3),
  ]) {
    testWidgets('$window: a content column in the middle, the cards in '
        '$columns columns', (tester) async {
      await _open(tester, window);
      final side = AppLayout.sideInset(
        window.width,
        maxWidth: AppLayout.wideMaxWidth,
      );
      final width = window.width - 2 * side;

      expect(tester.getTopLeft(find.text('Delegated Music Control')).dx, side);
      final card = (width - (columns - 1) * AppLayout.columnGap) / columns;
      expect(_myCards, findsNWidgets(4));
      expect(_columns(tester, _myCards), [
        for (var column = 0; column < columns; column++)
          closeTo(side + column * (card + AppLayout.columnGap), 0.01),
      ]);
      expect(tester.getSize(_myCards.first).width, closeTo(card, 0.01));
      // Rescan stands at the right edge of the content.
      expect(
        tester.getRect(find.text('Rescan')).right,
        closeTo(side + width, 0.01),
      );
      // The picture of the top bar too; the arrow 8 before the content (Figma: 12
      // instead of 20).
      expect(
        tester.getRect(find.byType(MyAvatar)).right,
        closeTo(side + width, 0.01),
      );
      expect(tester.getRect(find.byTooltip('Back')).left, side - 8);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a tall card leaves no hole: each card is 16 under the one above '
      'it in its column', (tester) async {
    await _open(tester, const Size(768, 1024));

    final cards = [
      for (final element in _myCards.evaluate())
        tester.getRect(find.byWidget(element.widget)),
    ];
    var stacked = 0;
    for (final card in cards) {
      final above = cards.where(
        (other) => other.left == card.left && other.bottom <= card.top,
      );
      if (above.isEmpty) continue;
      final nearest = above
          .map((other) => other.bottom)
          .reduce((a, b) => a > b ? a : b);
      expect(card.top - nearest, 16);
      stacked++;
    }
    // 4 cards in 2 columns: two of them are under another card.
    expect(stacked, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('1440 x 900, no device of a friend: the note is one of two '
      'columns, at the left like the cards', (tester) async {
    await _open(tester, const Size(1440, 900), friendsDevices: false);
    const side = (1440 - AppLayout.wideMaxWidth) / 2;
    const column = (AppLayout.wideMaxWidth - AppLayout.columnGap) / 2;

    final note = tester.getRect(
      find
          .ancestor(
            of: find.textContaining('When a friend gives you'),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    expect(note.left, side);
    expect(note.width, closeTo(column, 0.01));
    expect(tester.takeException(), isNull);
  });

  testWidgets('844 x 390 with notches: the content keeps clear of them', (
    tester,
  ) async {
    tester.view.padding = const FakeViewPadding(left: 47, right: 47);
    addTearDown(tester.view.resetPadding);
    await _open(tester, const Size(844, 390));
    // The room between the notches is 750: a tablet, with its side room of 32.
    const safe = 844 - 2 * 47.0;
    final padding = AppLayout.pagePadding(WindowSize.forWidth(safe));

    expect(
      tester.getTopLeft(find.text('Delegated Music Control')).dx,
      47 + padding,
    );
    for (final element in _myCards.evaluate()) {
      final card = tester.getRect(find.byWidget(element.widget));
      expect(card.left, greaterThanOrEqualTo(47 + padding));
      expect(card.right, lessThanOrEqualTo(844 - 47 - padding));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    '320 x 568: one column of cards, 16 apart, at 20 from the edges',
    (tester) async {
      await _open(tester, const Size(320, 568));

      expect(_columns(tester, _myCards), [20]);
      expect(tester.getSize(_myCards.first).width, 280);
      expect(
        tester.getTopLeft(_myCards.at(1)).dy -
            tester.getRect(_myCards.at(0)).bottom,
        16,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
