import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../core/api/api_exception.dart';
import '../../core/validation/field_rules.dart';
import '../../data/auth_repository.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/link_button.dart';
import '../../shared/widgets/page_introduction.dart';
import '../../shared/widgets/primary_button.dart';
import 'form_input.dart';

/// The Forgot password page: the user writes their email, and the backend sends
/// an email with a code that resets the password.
///
/// Figma: "Music Room — Forgot password" (`17:48774`) and the same page after
/// the send, "Forgot password (sent)" (`17:48795`).
///
/// - The big button is pale until the email looks like an email. A tap sends it
///   (`POST auth/forgot-password/`).
/// - **The page always says the same thing**: *If this email exists, a reset
///   code was sent.* The backend answers "yes" for an email that it does not
///   know too, so nobody can find out who has an account. (The banner goes away
///   when the user changes the email: it talks about the old one.)
/// - After the first send the link *I already have a code* shows. It opens the
///   Reset password page, where the user writes the code from the email.
/// - If the backend does not accept the text as an email (400), the message of
///   the backend shows under the field. Any other problem (no network, a crash)
///   shows an error banner.
class ForgotPasswordPage extends ConsumerStatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  ConsumerState<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends ConsumerState<ForgotPasswordPage> {
  // The only field, with its rule (the rules are in `field_rules.dart`).
  final _email = FormInput(emailError);

  /// Moves the page up and down. We need it to go back to the top when a banner
  /// shows.
  final _scroll = ScrollController();

  /// `true` while we wait for the answer of the backend.
  bool _isLoading = false;

  /// `true` once the backend said "yes" to a send. The link *I already have a
  /// code* shows from then on.
  bool _wasSent = false;

  /// The green banner. It shows after a send, and goes away when the user
  /// changes the email.
  bool _showSentBanner = false;

  /// The sentence of a problem that is not about the field (no network...). It
  /// shows in an error banner.
  String? _problemMessage;

  @override
  void initState() {
    super.initState();
    _email.focusNode.addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    _email.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    // The user left the field. From now on it shows its message (if it has one).
    // `mounted` is false when the page is closing: then there is nothing to draw.
    if (mounted && !_email.focusNode.hasFocus && !_email.left) {
      setState(() => _email.left = true);
    }
  }

  /// The user wrote in the field: the banners and the message of the backend
  /// are not true any more, and the big button may change.
  void _onChanged() {
    setState(() {
      _showSentBanner = false;
      _problemMessage = null;
      _email.serverError = null;
    });
  }

  /// The user pressed *done* (or Enter). It is the same as the big button, but
  /// only when the email is fine.
  void _onSubmitted(String text) {
    if (_email.isValid) _sendCode();
  }

  /// What the big button does: asks the backend for the email with the code.
  Future<void> _sendCode() async {
    // A second tap (or the keyboard) while we wait must not send it twice.
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _showSentBanner = false;
      _problemMessage = null;
      _email.serverError = null;
    });

    try {
      await ref
          .read(authRepositoryProvider)
          .forgotPassword(_email.controller.text);
    } catch (error) {
      // The user may have left the page while we waited. Then we do nothing:
      // the answer is not for anybody. (A page that is gone cannot use `ref`.)
      if (!mounted) return;
      final problem = ApiException.from(error);
      setState(() {
        _isLoading = false;
        final emailProblem = problem.fieldErrors['email'];
        if (problem.kind == ApiErrorKind.invalid && emailProblem != null) {
          _email.serverError = emailProblem;
        } else {
          _problemMessage = problem.message;
        }
      });
      _showBanner();
      return;
    }

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _wasSent = true;
      _showSentBanner = true;
    });
    _showBanner();
  }

  /// The banner is in the top part of the page, and the user may have scrolled
  /// down to press the big button. So go back to the top, once the page is drawn
  /// with the banner.
  void _showBanner() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Figma: the Top bar, with the back arrow and no profile button. The
            // user came from the Log in page.
            AppTopBar(
              title: 'Forgot password',
              onBack: () => context.go(AppRoutes.login),
            ),
            Expanded(
              child: SingleChildScrollView(
                controller: _scroll,
                // Figma: 60 pixels under the top bar, 28 pixels between the
                // groups.
                padding: const EdgeInsets.fromLTRB(20, 60, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const PageIntroduction(
                      title: 'Forgot your ',
                      accent: 'password?',
                      copy:
                          'Enter your email and we will send you a reset code.',
                    ),
                    const SizedBox(height: 28),
                    // The banner sits between the introduction and the field.
                    if (_showSentBanner) ...[
                      const AppBanner(
                        kind: AppBannerKind.success,
                        message: 'If this email exists, a reset code was sent.',
                      ),
                      const SizedBox(height: 28),
                    ] else if (_problemMessage != null) ...[
                      AppBanner(
                        kind: AppBannerKind.error,
                        message: _problemMessage!,
                      ),
                      const SizedBox(height: 28),
                    ],
                    // While we wait for the backend the field is pale.
                    AppTextField(
                      controller: _email.controller,
                      focusNode: _email.focusNode,
                      enabled: !_isLoading,
                      label: 'Email',
                      hintText: 'you@example.com',
                      errorText: _email.message,
                      keyboardType: TextInputType.emailAddress,
                      // No spelling help for an email address.
                      autocorrect: false,
                      textInputAction: TextInputAction.done,
                      onChanged: (_) => _onChanged(),
                      onSubmitted: _onSubmitted,
                    ),
                    const SizedBox(height: 28),
                    // `onPressed: null` gives the pale look (Figma draws only
                    // the active button). `isLoading` shows a spinner and
                    // ignores taps while we wait for the backend.
                    PrimaryButton(
                      label: 'Send reset code',
                      isLoading: _isLoading,
                      onPressed: _email.isValid ? _sendCode : null,
                    ),
                    if (_wasSent) ...[
                      const SizedBox(height: 28),
                      // Figma: a small cyan link, in the middle. It opens the
                      // Reset password page.
                      Center(
                        child: TextButton(
                          onPressed: () => context.go(AppRoutes.resetPassword),
                          style: linkButtonStyle,
                          child: const Text('I already have a code'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
