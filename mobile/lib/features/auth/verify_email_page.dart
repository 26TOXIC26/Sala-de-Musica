import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../shared/widgets/placeholder_page.dart';

/// The Verify email page.
///
/// For now it is only a placeholder, so that the Register page has a place to
/// go. Mini phase 1.8 builds the real page (Figma `17:48746`), and 1.10 makes
/// it work.
class VerifyEmailPage extends StatelessWidget {
  const VerifyEmailPage({super.key, this.email});

  /// The email that the code was sent to. `null` when the page was opened
  /// without it.
  final String? email;

  @override
  Widget build(BuildContext context) {
    final sentTo = email == null
        ? 'We sent you an email.'
        : 'We sent an email to $email.';

    return Scaffold(
      body: PlaceholderPage(
        title: 'Check your email',
        note: '$sentTo This page is built in mini phase 1.8.',
        // The page has no top bar yet, so it needs its own way out.
        extra: TextButton(
          onPressed: () => context.go(AppRoutes.home),
          child: const Text('Back to Home'),
        ),
      ),
    );
  }
}
