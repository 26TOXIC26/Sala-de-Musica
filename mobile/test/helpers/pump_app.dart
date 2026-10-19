import 'package:app/app/music_room_app.dart';
import 'package:app/app/router/app_router.dart';
import 'package:app/app/router/app_routes.dart';
import 'package:app/core/config/server_address_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A fake place to save settings, for a test. It starts with [values].
///
/// Nothing is written on the real disk.
Future<SharedPreferences> fakePreferences([
  Map<String, Object> values = const {},
]) async {
  SharedPreferences.setMockInitialValues(values);
  return SharedPreferences.getInstance();
}

/// Starts the whole app for a test, and returns its router.
///
/// - [location]: the address where the app starts.
/// - [preferences]: the place where settings are saved. Give the same one to
///   a second call to pretend that the app was closed and opened again.
Future<GoRouter> pumpApp(
  WidgetTester tester, {
  String location = AppRoutes.home,
  SharedPreferences? preferences,
}) async {
  final saved = preferences ?? await fakePreferences();
  final router = createRouter(initialLocation: location);
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(saved)],
      child: MusicRoomApp(router: router),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}
