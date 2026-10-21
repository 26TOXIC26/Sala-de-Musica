import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../shared/widgets/placeholder_page.dart';

/// The Home tab. It is empty for now. The real page comes in Phase 6.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return PlaceholderPage(
      title: 'Home',
      note: 'This page is empty for now. It is built in Phase 6.',
      // Ways to pages that have no other way in yet, only for us. They are not
      // in the release app. `context.go` opens the address (the browser
      // address changes too).
      extra: kReleaseMode
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(
                  onPressed: () => context.go(AppRoutes.register),
                  child: const Text('Open the Register page (/register)'),
                ),
                TextButton(
                  onPressed: () => context.go(AppRoutes.login),
                  child: const Text('Open the Log in page (/login)'),
                ),
                TextButton(
                  onPressed: () => context.go(AppRoutes.styleGuide),
                  child: const Text('Open the style guide (/dev)'),
                ),
              ],
            ),
    );
  }
}
