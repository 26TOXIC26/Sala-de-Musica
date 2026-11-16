import 'package:app/app/theme/app_layout.dart';
import 'package:app/features/people/access_layer_card.dart';
import 'package:app/features/profile/profile_frame.dart';
import 'package:app/shared/widgets/app_avatar.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The page of another user on every size of window (bonus VI.1): the frame of the
// Profile tab. A phone keeps Figma; a tablet has the column of the phone in the middle
// with Add friend about as wide as on a phone; from 760 of content the card of the
// person is a column of 340 on the left and the layers are on the right.

FakeAuthBackend _backend() => FakeAuthBackend()
  ..validAccess = fakeLogin.accessToken
  ..validRefresh = fakeLogin.refreshToken;

/// Opens the page of Finn, a stranger (the big button Add friend).
Future<void> _open(WidgetTester tester, Size window) async {
  await pumpApp(
    tester,
    location: '/profile/u-finn',
    adapter: _backend().adapter,
    window: window,
  );
}

/// The card of the person: the card (corners of 12) around the picture.
Rect _persona(WidgetTester tester) => tester.getRect(
  find
      .ancestor(
        of: find.byType(AppAvatar),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).borderRadius ==
                  BorderRadius.circular(12),
        ),
      )
      .first,
);

Finder get _addFriend => find.widgetWithText(PrimaryButton, 'Add friend');

void main() {
  setUpAll(loadAppFonts);

  for (final window in [
    const Size(844, 390),
    const Size(1024, 768),
    const Size(1440, 900),
    const Size(1920, 1080),
  ]) {
    testWidgets('$window: the card of the person on the left (340), the layers '
        'on the right, both 24 under the top bar', (tester) async {
      await _open(tester, window);
      final side = AppLayout.sideInset(
        window.width,
        maxWidth: ProfileFrame.maxWidth,
      );
      final width = window.width - 2 * side;
      expect(width, greaterThanOrEqualTo(ProfileFrame.twoColumnsFrom));

      final persona = _persona(tester);
      expect((persona.left, persona.width), (side, ProfileFrame.personaWidth));
      expect(persona.top, 64 + 24);
      final public = tester.getRect(find.byType(AccessLayerCard).first);
      final end = side + ProfileFrame.personaWidth + AppLayout.columnGap;
      expect(public.left, end);
      expect(public.right, closeTo(side + width, 0.01));
      expect(
        tester.getTopLeft(find.text('PRIVACY ARCHITECTURE')).dy,
        persona.top,
      );
      // The big button fills the card of the person, as on a phone.
      expect(tester.getSize(_addFriend).width, ProfileFrame.personaWidth - 32);
      expect(tester.getRect(find.byTooltip('Back')).left, side);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('768 x 1024: the column of the phone in the middle, Add friend '
      'as wide as on a phone', (tester) async {
    const window = Size(768, 1024);
    await _open(tester, window);
    final padding = AppLayout.pagePadding(WindowSize.medium);

    final persona = _persona(tester);
    expect((persona.left, persona.width), (padding, 768 - 2 * padding));
    final button = tester.getRect(_addFriend);
    expect(button.width, ProfileFrame.buttonMaxWidth);
    expect(button.center.dx, 768 / 2);
    expect(
      tester.getRect(find.byType(AccessLayerCard).first).top,
      greaterThan(persona.bottom),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('320 x 568: the phone keeps the big button over the card', (
    tester,
  ) async {
    await _open(tester, const Size(320, 568));

    expect(_persona(tester).width, 280);
    expect(tester.getSize(_addFriend).width, 280 - 32);
    expect(tester.takeException(), isNull);
  });
}
