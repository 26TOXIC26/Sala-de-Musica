import 'dart:async';

import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/data/my_profile.dart';
import 'package:app/data/my_profile_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

// A small router for the tests of the links to a profile (mini phases 8.4 to 8.6): a stub for
// each page, so a test sees only the link.

class FakeMe extends MyProfileController {
  @override
  Future<MyProfile> build() async =>
      const MyProfile(id: 'me-1', email: 'me@42.fr', displayName: 'Me');
}

/// A profile that is never there (it is still loading).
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

/// The address of the page on top (a page that was pushed counts: the address of the browser
/// does not change for it, but the router knows it).
String topLocation(GoRouter router) {
  return router.routerDelegate.currentConfiguration.last.matchedLocation;
}
