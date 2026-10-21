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
      // A way to a page that has no other way in yet, only for us. It is not in
      // the release app. `context.go` opens the address (the browser address
      // changes too). (The links to Register and Log in moved to the Welcome
      // page: a user who is signed in cannot open them any more.)
      extra: kReleaseMode
          ? null
          : TextButton(
              onPressed: () => context.go(AppRoutes.styleGuide),
              child: const Text('Open the style guide (/dev)'),
            ),
    );
  }
}
