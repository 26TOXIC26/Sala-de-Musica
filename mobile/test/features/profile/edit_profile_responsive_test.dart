import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_layout.dart';
import 'package:app/features/profile/edit_layer_card.dart';
import 'package:app/features/profile/photo_field.dart';
import 'package:app/features/profile/profile_frame.dart';
import 'package:app/shared/widgets/app_avatar.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/app_text_field.dart';
import 'package:app/shared/widgets/app_top_bar.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The Edit profile page on every size of window (bonus VI.1): a phone keeps Figma; a
// tablet has one form column of 560 in the middle; a big window has the photo and the
// fields about the person on the left (340) and the layers on the right (560); a phone
// held sideways keeps one column and puts the bar Save changes at the end of the list.

FakeAuthBackend _backend() => FakeAuthBackend()
  ..validAccess = fakeLogin.accessToken
  ..validRefresh = fakeLogin.refreshToken;

Future<void> _open(
  WidgetTester tester,
  Size window, {
  FakeAuthBackend? backend,
}) async {
  await pumpApp(
    tester,
    location: AppRoutes.editProfile,
    adapter: (backend ?? _backend()).adapter,
    window: window,
  );
}

Future<ResponseBody> _serverIsOff(RequestOptions options) async {
  throw DioException.connectionError(
    requestOptions: options,
    reason: 'The server is off (a fake, for the test).',
  );
}

Finder get _bigButton => find.widgetWithText(PrimaryButton, 'Save changes');

/// The bar of Save changes when it is stuck at the bottom (its color).
Finder get _bar =>
    find.ancestor(of: _bigButton, matching: find.byType(ColoredBox)).first;

Finder get _list => find.byType(SingleChildScrollView);

/// The ring of the photo: 4 around the picture.
Rect _ring(WidgetTester tester) =>
    tester.getRect(find.byType(AppAvatar)).inflate(4);

void main() {
  setUpAll(loadAppFonts);

  testWidgets('768 x 1024: one form column of 560 in the middle; the bar keeps '
      'the whole width, its button is as wide as on a phone, on the right', (
    tester,
  ) async {
    const window = Size(768, 1024);
    await _open(tester, window);
    const left = (768 - AppLayout.formMaxWidth) / 2;

    final photo = tester.getRect(find.byType(PhotoField));
    expect((photo.left, photo.width), (left, AppLayout.formMaxWidth));
    final card = tester.getRect(find.byType(EditLayerCard).first);
    expect((card.left, card.width), (left, AppLayout.formMaxWidth));
    expect(card.top, greaterThan(photo.bottom));
    // The ring is in the middle of the column, over the fields.
    expect(_ring(tester).center.dx, 768 / 2);
    expect(_ring(tester).bottom, lessThan(photo.top));

    final button = tester.getRect(_bigButton);
    expect(button.width, ProfileFrame.buttonMaxWidth);
    expect(button.right, left + AppLayout.formMaxWidth);
    expect(button.bottom, 1024 - 24);
    expect(tester.getRect(_bar).width, 768);
    // The back button of the top bar stands at the edge of the column.
    expect(tester.getRect(find.byTooltip('Back')).left, left);
    expect(tester.takeException(), isNull);
  });

  for (final window in [const Size(1024, 768), const Size(1440, 900)]) {
    testWidgets('$window: the photo and the fields on the left, the layers on '
        'the right; Save changes as wide as on a phone, under the content on '
        'the right', (tester) async {
      await _open(tester, window);
      final left = (window.width - ProfileFrame.editMaxWidth) / 2;

      final photo = tester.getRect(find.byType(PhotoField));
      expect((photo.left, photo.width), (left, ProfileFrame.personaWidth));
      final email = tester.getRect(find.widgetWithText(AppTextField, 'Email'));
      expect(email.width, ProfileFrame.personaWidth);
      final card = tester.getRect(find.byType(EditLayerCard).first);
      final end = left + ProfileFrame.personaWidth + AppLayout.columnGap;
      expect((card.left, card.width), (end, AppLayout.formMaxWidth));
      // Both columns start 24 under the top bar.
      expect(_ring(tester).top, 64 + 24);
      expect(tester.getTopLeft(find.text('PRIVACY ARCHITECTURE')).dy, 64 + 24);

      final button = tester.getRect(_bigButton);
      expect(button.width, ProfileFrame.buttonMaxWidth);
      expect(button.right, left + ProfileFrame.editMaxWidth);
      expect(button.bottom, window.height - 24);
      expect(tester.getRect(_bar).width, window.width);
      expect(tester.getRect(find.byTooltip('Back')).left, left);
      expect(tester.takeException(), isNull);
    });
  }

  group('a phone held sideways (844 x 390)', () {
    const window = Size(844, 390);

    testWidgets('one column; Save changes is the end of the list, not a bar '
        'that takes the little height', (tester) async {
      await _open(tester, window);
      const left = (844 - AppLayout.formMaxWidth) / 2;

      final photo = tester.getRect(find.byType(PhotoField));
      expect((photo.left, photo.width), (left, AppLayout.formMaxWidth));
      expect(find.descendant(of: _list, matching: _bigButton), findsOneWidget);
      expect(tester.getRect(_bigButton).top, greaterThan(390));
      // The Save of the top bar is always there.
      expect(find.byType(TopBarTextAction), findsOneWidget);

      await tester.drag(_list, const Offset(0, -5000));
      await tester.pumpAndSettle();
      final button = tester.getRect(_bigButton);
      expect(button.width, ProfileFrame.buttonMaxWidth);
      expect(button.right, left + AppLayout.formMaxWidth);
      expect(button.bottom, 390 - 24);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a problem after the Save of the top bar: the list scrolls '
        'down to its banner', (tester) async {
      final backend = _backend()..patchAnswer = _serverIsOff;
      await _open(tester, window, backend: backend);

      await tester.enterText(
        find.descendant(
          of: find.widgetWithText(AppTextField, 'Display name'),
          matching: find.byType(TextField),
        ),
        'Maya L.',
      );
      await tester.tap(find.byType(TopBarTextAction));
      await tester.pumpAndSettle();

      final banner = tester.getRect(find.byType(AppBanner));
      expect(banner.top, greaterThanOrEqualTo(64));
      expect(banner.bottom, lessThanOrEqualTo(390));
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('320 x 568: the bar of Figma stays at the bottom', (
    tester,
  ) async {
    await _open(tester, const Size(320, 568));

    final button = tester.getRect(_bigButton);
    expect((button.left, button.width), (20, 280));
    expect(button.bottom, 568 - 24);
    expect(tester.getRect(find.byType(PhotoField)).width, 280);
    expect(tester.takeException(), isNull);
  });

  testWidgets('1440 x 900, the profile cannot be loaded: the problem in the '
      'form column in the middle', (tester) async {
    final backend = _backend()..profileAnswer = _serverIsOff;
    await _open(tester, const Size(1440, 900), backend: backend);
    const left = (1440 - AppLayout.formMaxWidth) / 2;

    final banner = tester.getRect(find.byType(AppBanner));
    expect((banner.left, banner.width), (left, AppLayout.formMaxWidth));
    expect(tester.getRect(find.byTooltip('Back')).left, left);
    expect(tester.takeException(), isNull);
  });
}
