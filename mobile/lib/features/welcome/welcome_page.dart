import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../shared/widgets/placeholder_page.dart';
import '../../shared/widgets/primary_button.dart';
import '../../shared/widgets/secondary_button.dart';

/// The Welcome page: where a user who is not signed in lands.
///
/// This is a **placeholder**. It only has the two ways in, so the app can be
/// used while the real page (Figma `1:2487`, the picture, the teaser card, the
/// Google and Facebook buttons) is not built. It comes in mini phase 1.17.
class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PlaceholderPage(
        title: 'Welcome',
        note: 'This page is empty for now. It is built in mini phase 1.17.',
        extra: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PrimaryButton(
              label: 'Create account',
              onPressed: () => context.go(AppRoutes.register),
            ),
            const SizedBox(height: 12),
            SecondaryButton(
              kind: SecondaryButtonKind.card,
              label: 'Log in with Email',
              onPressed: () => context.go(AppRoutes.login),
            ),
            // Ways to pages that have no other way in yet, only for us. They
            // are not in the release app.
            if (!kReleaseMode) ...[
              TextButton(
                onPressed: () => context.go(AppRoutes.settings),
                child: const Text('Open Settings (/settings)'),
              ),
              TextButton(
                onPressed: () => context.go(AppRoutes.styleGuide),
                child: const Text('Open the style guide (/dev)'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
