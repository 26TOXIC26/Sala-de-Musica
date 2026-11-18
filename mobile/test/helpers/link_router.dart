import 'dart:async';

import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/data/my_profile.dart';
import 'package:app/data/my_profile_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class FakeMe extends MyProfileController {
  @override
  Future<MyProfile> build() async =>
      const MyProfile(id: 'me-1', email: 'me@42.fr', displayName: 'Me');
}

class FakeLoadingMe extends MyProfileController {
  @override
  Future<MyProfile> build() => Completer<MyProfile>().future;
}

GoRouter _router(Widget home) {
  return GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => Scaffold(body: home),
      ),
      GoRoute(
        path: AppRoutes.profile,
        builder: (context, state) =>
            const Scaffold(body: Text('The Profile tab')),
      ),
      GoRoute(
        path: AppRoutes.otherProfile,
        builder: (context, state) => Scaffold(
          body: Column(
            children: [
              Text('Page of ${state.pathParameters['userId']}'),
              TextButton(
                onPressed: () => context.pop(),
                child: const Text('back'),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

Future<GoRouter> pumpWithRouter(
  WidgetTester tester,
  Widget home, {
  MyProfileController Function()? profile,
}) async {
  final router = _router(home);
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [myProfileProvider.overrideWith(profile ?? FakeMe.new)],
      child: MaterialApp.router(theme: AppTheme.dark, routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

String topLocation(GoRouter router) {
  return router.routerDelegate.currentConfiguration.last.matchedLocation;
}
