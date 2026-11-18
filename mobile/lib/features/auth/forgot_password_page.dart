import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../core/api/api_exception.dart';
import '../../core/validation/field_rules.dart';
import '../../data/auth_repository.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/link_button.dart';
import '../../shared/widgets/page_introduction.dart';
import '../../shared/widgets/primary_button.dart';
import 'account_page_frame.dart';
import 'form_input.dart';

class ForgotPasswordPage extends ConsumerStatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  ConsumerState<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends ConsumerState<ForgotPasswordPage> {
  final _email = FormInput(emailError);

  final _scroll = ScrollController();

  bool _isLoading = false;

  bool _wasSent = false;

  bool _showSentBanner = false;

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
    if (mounted && !_email.focusNode.hasFocus && !_email.left) {
      setState(() => _email.left = true);
    }
  }

  void _onChanged() {
    setState(() {
      _showSentBanner = false;
      _problemMessage = null;
      _email.serverError = null;
    });
  }

  void _onSubmitted(String text) {
    if (_email.isValid) _sendCode();
  }

  Future<void> _sendCode() async {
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
          title: 'Forgot password',
          onBack: () => context.go(AppRoutes.login),
          phoneTopGap: 60,
          controller: _scroll,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const PageIntroduction(
                title: 'Forgot your ',
                accent: 'password?',
                copy: 'Enter your email and we will send you a reset code.',
              ),
              const SizedBox(height: 28),
              if (_showSentBanner) ...[
                const AppBanner(
                  kind: AppBannerKind.success,
                  message: 'If this email exists, a reset code was sent.',
                ),
                const SizedBox(height: 28),
              ] else if (_problemMessage != null) ...[
                AppBanner(kind: AppBannerKind.error, message: _problemMessage!),
                const SizedBox(height: 28),
              ],
              AppTextField(
                controller: _email.controller,
                focusNode: _email.focusNode,
                enabled: !_isLoading,
                label: 'Email',
                hintText: 'you@example.com',
                errorText: _email.message,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                textInputAction: TextInputAction.done,
                onChanged: (_) => _onChanged(),
                onSubmitted: _onSubmitted,
              ),
              const SizedBox(height: 28),
              PrimaryButton(
                label: 'Send reset code',
                isLoading: _isLoading,
                onPressed: _email.isValid ? _sendCode : null,
              ),
              if (_wasSent) ...[
                const SizedBox(height: 28),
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
    );
  }
}
