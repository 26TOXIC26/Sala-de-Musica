import 'package:app/app/router/app_routes.dart';
import 'package:app/features/profile/my_avatar.dart';
import 'package:app/shared/widgets/app_avatar.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The small round picture of the user in the header of a tab (mini phase 4.4). It
// shows the picture from `GET users/me/`, or the letters-free placeholder while the
// profile is not there (or the user has no picture).

Future<void> _openEvents(WidgetTester tester, FakeAuthBackend backend) async {
  tester.view.physicalSize = const Size(390, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await pumpApp(
    tester,
    location: AppRoutes.events,
    adapter: backend.adapter,
    settleTime: const Duration(milliseconds: 100),
  );
}

FakeAuthBackend _backend() {
  return FakeAuthBackend()
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken;
}

AppAvatar _avatar(WidgetTester tester) {
  return tester.widget<AppAvatar>(
    find.descendant(
      of: find.byType(MyAvatar),
      matching: find.byType(AppAvatar),
    ),
  );
}

/// The server is off: the call to the profile cannot be made.
Future<ResponseBody> _serverIsOff(RequestOptions options) async {
  throw DioException.connectionError(
    requestOptions: options,
    reason: 'The server is off (a fake, for the test).',
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('MyAvatar', () {
    testWidgets('is a picture of 32 by default', (tester) async {
      await _openEvents(tester, _backend());

      final avatar = _avatar(tester);
      expect(avatar.size, 32);
      // The sample user has no address of a picture.
      expect(avatar.image, isNull);
    });

    testWidgets('shows the picture that the profile of the user has', (
      tester,
    ) async {
      final backend = _backend()
        ..profile = {
          ...sampleProfile(),
          'avatar_url': 'https://example.com/me.png',
        };
      await _openEvents(tester, backend);

      final image = _avatar(tester).image;
      expect(image, isA<NetworkImage>());
      expect((image! as NetworkImage).url, 'https://example.com/me.png');
    });

    testWidgets('has no picture while the profile loads', (tester) async {
      tester.view.physicalSize = const Size(390, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final backend = _backend()
        ..profile = {
          ...sampleProfile(),
          'avatar_url': 'https://example.com/me.png',
        };
      await pumpApp(
        tester,
        location: AppRoutes.events,
        adapter: backend.adapter,
        settle: false,
        settleTime: Duration.zero,
      );

      // The first frame: the answer of the backend is not there yet.
      expect(_avatar(tester).image, isNull);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      expect(_avatar(tester).image, isA<NetworkImage>());
    });

    testWidgets('has no picture when the profile cannot be loaded', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await pumpApp(
        tester,
        location: AppRoutes.events,
        adapter: (_backend()..profileAnswer = _serverIsOff).adapter,
        settleTime: const Duration(milliseconds: 100),
      );

      expect(_avatar(tester).image, isNull);
      expect(tester.takeException(), isNull);
    });
  });
}
