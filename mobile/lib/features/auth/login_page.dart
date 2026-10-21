import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../core/api/api_exception.dart';
import '../../core/validation/field_rules.dart';
import '../../data/auth_controller.dart';
import '../../data/auth_repository.dart';
import '../../data/auth_session.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/link_button.dart';
import '../../shared/widgets/primary_button.dart';
import '../../shared/widgets/social_sign_in.dart';
import '../../shared/widgets/text_with_link.dart';
import 'form_input.dart';

/// What can go wrong when a user logs in. The page shows a banner for it.
enum LoginProblem {
  /// The backend said: wrong email or password. The banner is an error, and
  /// the two fields get the error line.
  wrongPassword,

  /// The backend said: the email is not verified yet. The banner is a warning
  /// with the link *Verify now*.
  notVerified,

  /// Something else went wrong (no network, a crash of the server, too slow...).
  /// The banner is an error with its own sentence.
  other;

  /// Reads the name that a debug address uses: `/login?problem=wrong-password`
  /// or `/login?problem=not-verified`. Anything else gives `null`.
  static LoginProblem? fromAddressName(String? name) {
    switch (name) {
      case 'wrong-password':
        return LoginProblem.wrongPassword;
      case 'not-verified':
        return LoginProblem.notVerified;
    }
    return null;
  }
}

/// The Log in page: a user with an account comes back.
///
/// Figma: "Music Room — Log in" (`17:48605`), with the variants "wrong
/// password" (`17:48649`) and "email not verified" (`17:48697`).
///
/// The look came in mini phase 1.11, and the real work in 1.12:
///
/// - The big button is pale until the email looks like an email and a password
///   is written. A tap sends them (`POST auth/login/`).
/// - A good answer signs the user in (the login is saved) and opens Home.
/// - A wrong email or password (401) shows the error banner, and gives both
///   fields the error line. An email that is not verified (403) shows the warning
///   banner, and *Verify now* opens the Verify page with the email. Any other
///   problem (no network...) shows an error banner with its sentence.
class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key, this.problem});

  /// The banner to show when the page opens. Only for looking at the frames of
  /// Figma in a debug build (the address `/login?problem=...`): in real use the
  /// answer of the backend decides.
  final LoginProblem? problem;

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  // The 2 fields, each with its rule (the rules are in `field_rules.dart`). The
  // password only has to be written: the backend knows if it is right.
  final _email = FormInput(emailError);
  final _password = FormInput(loginPasswordError);

  /// Moves the page up and down. We need it to go back to the top when a banner
  /// shows.
  final _scroll = ScrollController();

  /// `true` while we wait for the answer of the backend.
  bool _isLoading = false;

  /// What went wrong, for the banner. `null` means: nothing to say.
  LoginProblem? _problem;

  /// The sentence of a [LoginProblem.other].
  String? _problemMessage;

  List<FormInput> get _inputs => [_email, _password];

  /// Can the user press the big button? Only when the 2 values are fine.
  bool get _isValid => _inputs.every((input) => input.isValid);

  @override
  void initState() {
    super.initState();
    _problem = widget.problem;
    for (final input in _inputs) {
      input.focusNode.addListener(() => _onFocusChanged(input));
    }
  }

  @override
  void dispose() {
    for (final input in _inputs) {
      input.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  void _onFocusChanged(FormInput input) {
    // The user left the field. From now on it shows its message (if it has one).
    // `mounted` is false when the page is closing: then there is nothing to draw.
    if (mounted && !input.focusNode.hasFocus && !input.left) {
      setState(() => input.left = true);
    }
  }

  /// The user wrote in a field: the banner and the error lines are not true any
  /// more, and the big button may change.
  void _onChanged() {
    setState(() {
      _problem = null;
      _problemMessage = null;
    });
  }

  /// The user pressed *done* (or Enter) in the password field. It is the same
  /// as the big button, but only when the 2 values are fine.
  void _onPasswordSubmitted(String text) {
    if (_isValid) _logIn();
  }

  /// What the big button does: sends the email and the password.
  Future<void> _logIn() async {
    // A second tap (or the keyboard) while we wait must not send it twice.
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _problem = null;
      _problemMessage = null;
    });

    final AuthSession session;
    try {
      session = await ref
          .read(authRepositoryProvider)
          .login(
            email: _email.controller.text,
            password: _password.controller.text,
          );
    } catch (error) {
      // The user may have left the page while we waited.
      if (!mounted) return;
      final problem = ApiException.from(error);
      setState(() {
        _isLoading = false;
        switch (problem.kind) {
          case ApiErrorKind.unauthorized:
            _problem = LoginProblem.wrongPassword;
          case ApiErrorKind.emailNotVerified:
            _problem = LoginProblem.notVerified;
          default:
            _problem = LoginProblem.other;
            _problemMessage = problem.message;
        }
      });
      _showBanner();
      return;
    }

    // The user may have left the page while we waited. Then we do nothing: the
    // answer is not for anybody. (A page that is gone cannot use `ref`.)
    if (!mounted) return;

    // The password is right and the email is verified: save the login.
    await ref.read(authControllerProvider.notifier).signIn(session);
    if (!mounted) return;
    context.go(AppRoutes.home);
  }

  /// *Verify now*: opens the Verify page with the email that was written.
  void _openVerify() {
    final email = cleanEmail(_email.controller.text);
    context.go(
      email.isEmpty ? AppRoutes.verifyEmail : AppRoutes.verifyEmailFor(email),
    );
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
            // Figma: the Top bar, with the back arrow and no profile button.
            AppTopBar(
              title: 'Log in',
              // The Welcome page does not exist yet (mini phase 1.17). Until
              // then the arrow goes to the Home tab.
              onBack: () => context.go(AppRoutes.home),
            ),
            Expanded(
              child: SingleChildScrollView(
                controller: _scroll,
                // Figma: 44 pixels under the top bar, 24 pixels between the
                // groups.
                padding: const EdgeInsets.fromLTRB(20, 44, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _Title(),
                    // The banner sits under the title, 24 pixels from it and
                    // from the fields.
                    if (_problem != null) ...[
                      const SizedBox(height: 24),
                      _banner(_problem!),
                    ],
                    const SizedBox(height: 24),
                    // Figma: the "Credentials" group, 16 pixels between its
                    // parts. For a wrong password both fields have the error
                    // line (and no message: the banner says it). While we wait
                    // for the backend the fields are pale.
                    AppTextField(
                      controller: _email.controller,
                      focusNode: _email.focusNode,
                      enabled: !_isLoading,
                      label: 'Email',
                      hintText: 'you@example.com',
                      errorText: _email.message,
                      hasError: _problem == LoginProblem.wrongPassword,
                      keyboardType: TextInputType.emailAddress,
                      // No spelling help for an email address.
                      autocorrect: false,
                      textInputAction: TextInputAction.next,
                      onChanged: (_) => _onChanged(),
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      controller: _password.controller,
                      focusNode: _password.focusNode,
                      enabled: !_isLoading,
                      label: 'Password',
                      hintText: 'Enter your password',
                      errorText: _password.message,
                      hasError: _problem == LoginProblem.wrongPassword,
                      isPassword: true,
                      textInputAction: TextInputAction.done,
                      onChanged: (_) => _onChanged(),
                      onSubmitted: _onPasswordSubmitted,
                    ),
                    const SizedBox(height: 16),
                    // Figma: the link is on the left. The Forgot password page
                    // comes in mini phase 1.15.
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () {},
                        style: linkButtonStyle,
                        child: const Text('Forgot password?'),
                      ),
                    ),
                    const SizedBox(height: 24),
                    // `onPressed: null` gives the pale look (Figma draws only
                    // the active button). `isLoading` shows a spinner and
                    // ignores taps while we wait for the backend.
                    PrimaryButton(
                      label: 'Log in',
                      isLoading: _isLoading,
                      onPressed: _isValid ? _logIn : null,
                    ),
                    const SizedBox(height: 24),
                    // The buttons do nothing yet (mini phase 1.18).
                    SocialSignIn(onGoogle: () {}, onFacebook: () {}),
                    const SizedBox(height: 24),
                    TextWithLink(
                      text: 'New here? ',
                      linkLabel: 'Create account',
                      onPressed: () => context.go(AppRoutes.register),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The banner of a problem.
  Widget _banner(LoginProblem problem) {
    switch (problem) {
      case LoginProblem.wrongPassword:
        return const AppBanner(
          kind: AppBannerKind.error,
          message: 'Wrong email or password.',
        );
      case LoginProblem.notVerified:
        return AppBanner(
          kind: AppBannerKind.warning,
          message: 'Your email is not verified yet. Check your inbox.',
          linkLabel: 'Verify now',
          onLinkPressed: _openVerify,
        );
      case LoginProblem.other:
        return AppBanner(
          kind: AppBannerKind.error,
          message: _problemMessage ?? 'Something went wrong. Try again.',
        );
    }
  }
}

/// "Welcome back", with the word "back" in italic and cyan.
///
/// Figma: the "Introduction" frame (only a title). Title/28/SemiBold.
class _Title extends StatelessWidget {
  const _Title();

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        style: AppText.title28,
        children: [
          const TextSpan(text: 'Welcome '),
          TextSpan(
            text: 'back',
            style: AppText.title28Italic.copyWith(
              color: AppColors.actionPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
