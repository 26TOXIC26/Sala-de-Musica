import 'dart:convert';

import 'package:app/app/router/app_routes.dart';
import 'package:app/features/home/home_page.dart';
import 'package:app/features/offline/cant_reach_server_page.dart';
import 'package:app/shared/widgets/offline_pill.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/fake_http_adapter.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/memory_token_store.dart';
import '../../helpers/pump_app.dart';

// Bonus VI.4, *Offline Mode*: a phone that saved the playlists can open the app without the
// server (*Continue offline* on the page *Can't reach the server*).

/// A server that is off.
final _off = FakeHttpAdapter((options) async {
  throw DioException.connectionError(
    requestOptions: options,
    reason: 'The server is off (a fake, for the test).',
  );
});

/// The preferences of a phone that saved the list of playlists a minute ago.
Future<SharedPreferences> _phoneWithACopy() => fakePreferences({
  'offline.cache.playlists': jsonEncode({
    'savedAt': DateTime.now().toIso8601String(),
    'data': [samplePlaylist()],
  }),
});

Finder _continueOffline() => find.text('Continue offline');

void main() {
  setUpAll(loadAppFonts);

  Future<void> start(WidgetTester tester, {required bool withCopy}) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      location: AppRoutes.home,
      tokenStore: MemoryTokenStore(fakeLogin),
      adapter: _off,
      preferences: withCopy ? await _phoneWithACopy() : null,
    );
  }

  testWidgets('without a saved copy the page has no Continue offline', (
    tester,
  ) async {
    await start(tester, withCopy: false);

    expect(find.byType(CantReachServerPage), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('Change server address'), findsOneWidget);
    expect(_continueOffline(), findsNothing);
  });

  testWidgets(
    'with a saved copy the page offers Continue offline, and the pill does not repeat it',
    (tester) async {
      await start(tester, withCopy: true);

      expect(find.byType(CantReachServerPage), findsOneWidget);
      expect(_continueOffline(), findsOneWidget);
      expect(find.byType(OfflinePill), findsNothing);
    },
  );

  testWidgets(
    'Continue offline opens the app, and the pill says that the data is saved',
    (tester) async {
      await start(tester, withCopy: true);

      await tester.tap(_continueOffline());
      await tester.pumpAndSettle();

      expect(find.byType(CantReachServerPage), findsNothing);
      expect(find.byType(HomePage), findsOneWidget);
      expect(find.text('Offline · showing saved data'), findsOneWidget);
    },
  );
}
