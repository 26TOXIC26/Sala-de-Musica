import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../core/api/api_exception.dart';
import '../../core/validation/field_rules.dart';
import '../../data/auth_controller.dart';
import '../../data/auth_repository.dart';
import '../../data/auth_session.dart';
import '../../data/google_sign_in_service.dart';
import '../../data/pending_verification.dart';
import '../../data/social_login.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/google_web_button.dart';
import '../../shared/widgets/link_button.dart';
import '../../shared/widgets/page_introduction.dart';
import '../../shared/widgets/primary_button.dart';
import '../../shared/widgets/social_sign_in.dart';
import '../../shared/widgets/text_with_link.dart';
import 'account_page_frame.dart';
import 'form_input.dart';

enum LoginProblem {
  wrongPassword,

  notVerified,

  other;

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

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key, this.problem});

  final LoginProblem? problem;

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _email = FormInput(emailError);
  final _password = FormInput(loginPasswordError);

  final _scroll = ScrollController();

  bool _isLoading = false;

  LoginProblem? _problem;

  String? _problemMessage;

  String? _waitToken;

  bool _signingIn = false;

  bool get _busy => _isLoading || _signingIn;

  List<FormInput> get _inputs => [_email, _password];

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
    if (mounted && !input.focusNode.hasFocus && !input.left) {
      setState(() => input.left = true);
    }
  }

  void _onChanged() {
    setState(() {
      _problem = null;
      _problemMessage = null;
      _waitToken = null;
    });
  }

  void _onPasswordSubmitted(String text) {
    if (_isValid) _logIn();
  }

  Future<void> _signInWithGoogle() {
    return _runSignIn((login) => login.run('google', stillHere: () => mounted));
  }

  Future<void> _signInWithGoogleToken(String token) {
    return _runSignIn(
      (login) => login.runWithToken('google', token, stillHere: () => mounted),
    );
  }

  GoogleWebSignIn? _googleWeb() {
    final google = ref.watch(googleSignInServiceProvider);
    if (google == null || !google.needsRenderedButton) return null;
    return GoogleWebSignIn(
      ready: google.ready,
      tokens: google.tokens,
      onToken: _signInWithGoogleToken,
    );
  }

  Future<void> _runSignIn(
    Future<SocialLoginResult> Function(SocialLogin login) start,
  ) async {
    if (_busy) return;
    setState(() {
      _signingIn = true;
      _problem = null;
      _problemMessage = null;
    });

    final result = await start(ref.read(socialLoginProvider));

    if (!mounted) return;
    setState(() => _signingIn = false);

    switch (result.outcome) {
      case SocialLoginOutcome.signedIn:
        context.go(AppRoutes.home);
      case SocialLoginOutcome.unavailable:
      case SocialLoginOutcome.failed:
        setState(() {
          _problem = LoginProblem.other;
          _problemMessage = result.message;
        });
        _showBanner();
      case SocialLoginOutcome.abandoned:
      case SocialLoginOutcome.cancelled:
        break;
    }
  }

  Future<void> _logIn() async {
    if (_busy) return;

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
      if (!mounted) return;
      final problem = ApiException.from(error);
      setState(() {
        _isLoading = false;
        switch (problem.kind) {
          case ApiErrorKind.unauthorized:
            _problem = LoginProblem.wrongPassword;
          case ApiErrorKind.emailNotVerified:
            _problem = LoginProblem.notVerified;
            _waitToken = problem.waitToken;
          default:
            _problem = LoginProblem.other;
            _problemMessage = problem.message;
        }
      });
      _showBanner();
      return;
    }

    if (!mounted) return;

    await ref.read(authControllerProvider.notifier).signIn(session);
    if (!mounted) return;
    context.go(AppRoutes.home);
  }

  void _openVerify() {
    final email = cleanEmail(_email.controller.text);
    if (email.isEmpty) {
      context.go(AppRoutes.verifyEmail);
      return;
    }
    ref
        .read(pendingVerificationProvider.notifier)
        .set(PendingVerification(email: email, waitToken: _waitToken));
    context.go(AppRoutes.verifyEmailFor(email));
  }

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
        child: AccountPageFrame(
          title: 'Log in',
          onBack: () => context.go(AppRoutes.welcome),
          phoneTopGap: 44,
          controller: _scroll,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const PageIntroduction(title: 'Welcome ', accent: 'back'),
              if (_problem != null) ...[
                const SizedBox(height: 24),
                _banner(_problem!),
              ],
              const SizedBox(height: 24),
              AppTextField(
                controller: _email.controller,
                focusNode: _email.focusNode,
                enabled: !_busy,
                label: 'Email',
                hintText: 'you@example.com',
                errorText: _email.message,
                hasError: _problem == LoginProblem.wrongPassword,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                textInputAction: TextInputAction.next,
                onChanged: (_) => _onChanged(),
              ),
              const SizedBox(height: 16),
              AppTextField(
                controller: _password.controller,
                focusNode: _password.focusNode,
                enabled: !_busy,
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
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => context.go(AppRoutes.forgotPassword),
                  style: linkButtonStyle,
                  child: const Text('Forgot password?'),
                ),
              ),
              const SizedBox(height: 24),
              PrimaryButton(
                label: 'Log in',
                isLoading: _isLoading,
                onPressed: _isValid && !_signingIn ? _logIn : null,
              ),
              const SizedBox(height: 24),
              SocialSignIn(
                onGoogle: _busy ? null : _signInWithGoogle,
                isLoading: _signingIn,
                googleWeb: _googleWeb(),
              ),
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
    );
  }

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
