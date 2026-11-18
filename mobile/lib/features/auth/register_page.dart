import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../core/api/api_exception.dart';
import '../../core/validation/field_rules.dart';
import '../../data/auth_repository.dart';
import '../../data/google_sign_in_service.dart';
import '../../data/pending_verification.dart';
import '../../data/social_login.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/google_web_button.dart';
import '../../shared/widgets/page_introduction.dart';
import '../../shared/widgets/primary_button.dart';
import '../../shared/widgets/social_sign_in.dart';
import '../../shared/widgets/text_with_link.dart';

import 'account_page_frame.dart';
import 'form_input.dart';

class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key});

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  final _name = FormInput(displayNameError);
  final _email = FormInput(emailError);
  final _password = FormInput(passwordError);

  final _scroll = ScrollController();

  bool _isLoading = false;

  String? _problem;

  bool _signingIn = false;

  bool get _busy => _isLoading || _signingIn;

  List<FormInput> get _inputs => [_name, _email, _password];

  bool get _isValid => _inputs.every((input) => input.isValid);

  @override
  void initState() {
    super.initState();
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

  void _onChanged(FormInput input) {
    setState(() => input.serverError = null);
  }

  void _onPasswordSubmitted(String text) {
    if (_isValid) _createAccount();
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
    });

    final result = await start(ref.read(socialLoginProvider));

    if (!mounted) return;
    setState(() => _signingIn = false);

    switch (result.outcome) {
      case SocialLoginOutcome.signedIn:
        context.go(AppRoutes.home);
      case SocialLoginOutcome.unavailable:
      case SocialLoginOutcome.failed:
        setState(() => _problem = result.message);
        _scrollToTop();
      case SocialLoginOutcome.abandoned:
      case SocialLoginOutcome.cancelled:
        break;
    }
  }

  Future<void> _createAccount() async {
    if (_busy) return;

    setState(() {
      _isLoading = true;
      _problem = null;
      for (final input in _inputs) {
        input.serverError = null;
      }
    });

    final PendingVerification pending;
    try {
      pending = await ref
          .read(authRepositoryProvider)
          .register(
            email: _email.controller.text,
            password: _password.controller.text,
            displayName: _name.controller.text,
          );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _showProblem(ApiException.from(error));
      });
      return;
    }

    if (!mounted) return;
    ref.read(pendingVerificationProvider.notifier).set(pending);
    context.go(AppRoutes.verifyEmailFor(pending.email));
  }

  void _showProblem(ApiException problem) {
    final fields = {
      'display_name': _name,
      'email': _email,
      'password': _password,
    };

    for (final entry in problem.fieldErrors.entries) {
      final input = fields[entry.key];
      if (input != null) {
        input.serverError = _capitalized(entry.value);
      } else {
        _problem ??= _capitalized(entry.value);
      }
    }
    if (problem.fieldErrors.isEmpty) {
      _problem = _capitalized(problem.message);
    }

    _scrollToTop();
  }

  void _scrollToTop() {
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
          title: 'Create account',
          onBack: () => context.go(AppRoutes.welcome),
          phoneTopGap: 32,
          controller: _scroll,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const PageIntroduction(
                title: 'Join the ',
                accent: 'room',
                copy:
                    'Create an account to vote on tracks and build '
                    'playlists with friends.',
              ),
              if (_problem != null) ...[
                const SizedBox(height: 24),
                AppBanner(kind: AppBannerKind.error, message: _problem!),
              ],
              const SizedBox(height: 24),
              AppTextField(
                controller: _name.controller,
                focusNode: _name.focusNode,
                enabled: !_busy,
                label: 'Display name',
                hintText: 'Your name',
                errorText: _name.message,
                keyboardType: TextInputType.name,
                textInputAction: TextInputAction.next,
                onChanged: (_) => _onChanged(_name),
              ),
              const SizedBox(height: 16),
              AppTextField(
                controller: _email.controller,
                focusNode: _email.focusNode,
                enabled: !_busy,
                label: 'Email',
                hintText: 'you@example.com',
                errorText: _email.message,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                textInputAction: TextInputAction.next,
                onChanged: (_) => _onChanged(_email),
              ),
              const SizedBox(height: 16),
              AppTextField(
                controller: _password.controller,
                focusNode: _password.focusNode,
                enabled: !_busy,
                label: 'Password',
                hintText: 'Create a password',
                helperText: 'At least 8 characters',
                errorText: _password.message,
                isPassword: true,
                textInputAction: TextInputAction.done,
                onChanged: (_) => _onChanged(_password),
                onSubmitted: _onPasswordSubmitted,
              ),
              const SizedBox(height: 24),
              PrimaryButton(
                label: 'Create account',
                isLoading: _isLoading,
                onPressed: _isValid && !_signingIn ? _createAccount : null,
              ),
              const SizedBox(height: 24),
              SocialSignIn(
                onGoogle: _busy ? null : _signInWithGoogle,
                isLoading: _signingIn,
                googleWeb: _googleWeb(),
              ),
              const SizedBox(height: 24),
              TextWithLink(
                text: 'Already have an account? ',
                linkLabel: 'Log in',
                onPressed: () => context.go(AppRoutes.login),
              ),
              const SizedBox(height: 24),
              const _TermsLine(),
            ],
          ),
        ),
      ),
    );
  }
}

class _TermsLine extends StatelessWidget {
  const _TermsLine();

  @override
  Widget build(BuildContext context) {
    final soft = AppText.body12.copyWith(color: AppColors.textSoft);
    final strong = AppText.body12.copyWith(color: AppColors.textPrimary);

    return Text.rich(
      textAlign: TextAlign.center,
      TextSpan(
        style: soft,
        children: [
          const TextSpan(text: 'By continuing, you agree to our '),
          TextSpan(text: 'Terms', style: strong),
          const TextSpan(text: ' and '),
          TextSpan(text: 'Privacy.', style: strong),
        ],
      ),
    );
  }
}

String _capitalized(String text) {
  if (text.isEmpty) return text;
  return text[0].toUpperCase() + text.substring(1);
}
