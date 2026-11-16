import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_layout.dart';
import 'package:app/features/friends/friends_layout.dart';
import 'package:app/features/friends/person_card.dart';
import 'package:app/features/friends/request_card.dart';
import 'package:app/shared/widgets/app_tab_bar.dart';
import 'package:app/shared/widgets/app_text_field.dart';
import 'package:app/shared/widgets/empty_state.dart';
import 'package:app/shared/widgets/person_row.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The Friends page on every size of window (bonus VI.1): a phone keeps Figma; a wide
// window centers the content (at most 1240), keeps the tabs and the search box about
// as wide as a phone on the left, and puts the cards in columns (12 between two rows,
// like the 12 between two cards of a phone).

/// Maya has 9 friends and 4 requests that wait.
FakeAuthBackend _backend() {
  return FakeAuthBackend()
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken
    ..friendships = [
      ...sampleFriendships(),
      for (var i = 0; i < 7; i++)
        friendshipRow(
          id: 'fx$i',
          senderId: sampleUserId,
          senderName: 'Maya Lin',
          receiverId: 'ux$i',
          receiverName: 'Friend $i',
        ),
      for (var i = 0; i < 3; i++)
        friendshipRow(
          id: 'fr$i',
          senderId: 'ur$i',
          senderName: 'Asker $i',
          receiverId: sampleUserId,
          receiverName: 'Maya Lin',
          status: 'PENDING',
        ),
    ];
}

Future<void> _open(
  WidgetTester tester,
  Size window, {
  FakeAuthBackend? backend,
}) async {
  await pumpApp(
    tester,
    location: AppRoutes.friends,
    adapter: (backend ?? _backend()).adapter,
    window: window,
    settleTime: const Duration(milliseconds: 100),
  );
}

/// The left and the width of the content in a window of [window].
(double, double) _content(Size window) {
  final side = AppLayout.sideInset(
    window.width,
    maxWidth: FriendsLayout.maxWidth,
  );
  return (side, window.width - 2 * side);
}

/// The width of one card when [columns] cards share [width].
double _cardWidth(double width, int columns) =>
    (width - (columns - 1) * FriendsLayout.columnGap) / columns;

/// The lefts of the cards found by [cards], each one once, from left to right.
List<double> _columns(WidgetTester tester, Finder cards) {
  final lefts = {
    for (final element in cards.evaluate())
      tester.getTopLeft(find.byWidget(element.widget)).dx,
  }.toList()..sort();
  return lefts;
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
    testWidgets('$window: the friends in $columns columns; the tabs and the '
        'search box on the left, as wide as a phone', (tester) async {
      await _open(tester, window);
      final (left, width) = _content(window);

      final tabs = tester.getRect(find.byType(AppTabBar));
      expect((tabs.left, tabs.width), (left, FriendsLayout.barMaxWidth));
      final search = tester.getRect(find.byType(AppTextField));
      expect((search.left, search.width), (left, FriendsLayout.barMaxWidth));

      final rows = find.byType(PersonRow);
      expect(rows, findsNWidgets(9));
      final card = _cardWidth(width, columns);
      expect(_columns(tester, rows), [
        for (var column = 0; column < columns; column++)
          closeTo(left + column * (card + FriendsLayout.columnGap), 0.01),
      ]);
      expect(tester.getSize(rows.first).width, closeTo(card, 0.01));
      expect(card, greaterThanOrEqualTo(FriendsLayout.minCardWidth));
      // 12 between two rows, like the phone.
      final first = tester.getRect(rows.at(0));
      final under = tester.getRect(rows.at(columns));
      expect(under.top - first.bottom, FriendsLayout.rowGap);
      // The back button of the top bar stands at the edge of the content.
      expect(tester.getRect(find.byTooltip('Back')).left, left);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('1440 x 900, Requests: the cards in 3 columns', (tester) async {
    const window = Size(1440, 900);
    await _open(tester, window);
    await tester.tap(find.text('Requests 4'));
    await tester.pumpAndSettle();
    final (left, width) = _content(window);

    final cards = find.byType(RequestCard);
    expect(cards, findsNWidgets(4));
    final card = _cardWidth(width, 3);
    expect(_columns(tester, cards), [
      for (var column = 0; column < 3; column++)
        closeTo(left + column * (card + FriendsLayout.columnGap), 0.01),
    ]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('1440 x 900, Find people: the cards of a row are as high as '
      'each other', (tester) async {
    await _open(tester, const Size(1440, 900));
    await tester.tap(find.text('Find people'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'a');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    final cards = find.byType(PersonCard);
    expect(cards.evaluate().length, greaterThanOrEqualTo(3));
    final heights = {
      for (var index = 0; index < 3; index++)
        tester.getSize(cards.at(index)).height,
    };
    expect(heights, hasLength(1));
    final tops = {
      for (var index = 0; index < 3; index++)
        tester.getTopLeft(cards.at(index)).dy,
    };
    expect(tops, hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('1440 x 900, no friends: the empty state as wide as a phone, in '
      'the middle', (tester) async {
    await _open(
      tester,
      const Size(1440, 900),
      backend: _backend()..friendships = [],
    );

    final empty = tester.getRect(find.byType(EmptyState));
    expect(empty.width, FriendsLayout.emptyMaxWidth);
    expect(empty.center.dx, 1440 / 2);
    expect(
      tester.getSize(find.widgetWithText(PrimaryButton, 'Find people')).width,
      FriendsLayout.emptyMaxWidth,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('320 x 568: one column, the tabs spread over the width', (
    tester,
  ) async {
    await _open(tester, const Size(320, 568));

    expect(tester.getRect(find.byType(AppTabBar)).width, 280);
    expect(tester.getRect(find.byType(AppTextField)).width, 280);
    final rows = find.byType(PersonRow);
    expect(_columns(tester, rows), [20]);
    expect(tester.getSize(rows.first).width, 280);
    expect(
      tester.getTopLeft(rows.at(1)).dy - tester.getRect(rows.at(0)).bottom,
      12,
    );
    expect(tester.takeException(), isNull);
  });
}
