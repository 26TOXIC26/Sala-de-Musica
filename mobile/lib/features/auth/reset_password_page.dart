import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../core/api/api_exception.dart';
import '../../core/clipboard/clipboard_text.dart';
import '../../core/validation/field_rules.dart';
import '../../data/auth_repository.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/page_introduction.dart';
import '../../shared/widgets/primary_button.dart';
import 'account_page_frame.dart';
import 'form_input.dart';

class ResetPasswordPage extends ConsumerStatefulWidget {
  const ResetPasswordPage({super.key});

  @override
  ConsumerState<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends ConsumerState<ResetPasswordPage> {
  final _code = FormInput(resetCodeError);
  final _password = FormInput(passwordError);
  late final _confirm = FormInput(
    (text) => confirmPasswordError(text, _password.controller.text),
  );

  final _scroll = ScrollController();

  bool _isLoading = false;

  String? _problemMessage;

  List<FormInput> get _inputs => [_code, _password, _confirm];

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

  void _onChanged() {
    setState(() {
      _problemMessage = null;
      for (final input in _inputs) {
        input.serverError = null;
      }
    });
  }

  Future<void> _paste() async {
    final text = await readClipboardText();
    if (!mounted || text == null) return;

    _code.controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    _onChanged();
  }

  void _onSubmitted(String text) {
    if (_isValid) _resetPassword();
  }

  Future<void> _resetPassword() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _problemMessage = null;
      for (final input in _inputs) {
        input.serverError = null;
      }
    });

    try {
      await ref
          .read(authRepositoryProvider)
          .resetPassword(
            code: _code.controller.text,
            newPassword: _password.controller.text,
          );
    } catch (error) {
      if (!mounted) return;
      final problem = ApiException.from(error);
      setState(() {
        _isLoading = false;
        if (problem.kind == ApiErrorKind.invalid) {
          _showFieldProblems(problem);
        } else {
          _problemMessage = problem.message;
        }
      });
      _showBanner();
      return;
    }

    if (!mounted) return;
    context.go(AppRoutes.passwordUpdated);
  }

  void _showFieldProblems(ApiException problem) {
    final codeProblem = problem.fieldErrors['token'];
    final passwordProblem = problem.fieldErrors['new_password'];
    _code.serverError = codeProblem;
    _password.serverError = passwordProblem;
    if (codeProblem == null && passwordProblem == null) {
      _code.serverError = problem.message;
    }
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
          title: 'Reset password',
          onBack: () => context.go(AppRoutes.forgotPassword),
          phoneTopGap: 48,
          controller: _scroll,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const PageIntroduction(title: 'A fresh ', accent: 'start'),
              const SizedBox(height: 28),
              if (_problemMessage != null) ...[
                AppBanner(kind: AppBannerKind.error, message: _problemMessage!),
                const SizedBox(height: 28),
              ],
              AppTextField(
                controller: _code.controller,
                focusNode: _code.focusNode,
                enabled: !_isLoading,
                label: 'Reset code',
                hintText: 'Enter your code',
                errorText: _code.message,
                actionLabel: 'Paste',
                onActionPressed: _paste,
                autocorrect: false,
                textInputAction: TextInputAction.next,
                onChanged: (_) => _onChanged(),
              ),
              const SizedBox(height: 20),
              AppTextField(
                controller: _password.controller,
                focusNode: _password.focusNode,
                enabled: !_isLoading,
                label: 'New password',
                hintText: 'Create a password',
                helperText: 'At least 8 characters',
                errorText: _password.message,
                isPassword: true,
                textInputAction: TextInputAction.next,
                onChanged: (_) => _onChanged(),
              ),
              const SizedBox(height: 20),
              AppTextField(
                controller: _confirm.controller,
                focusNode: _confirm.focusNode,
                enabled: !_isLoading,
                label: 'Confirm new password',
                hintText: 'Re-enter your password',
                errorText: _confirm.message,
                isPassword: true,
                textInputAction: TextInputAction.done,
                onChanged: (_) => _onChanged(),
                onSubmitted: _onSubmitted,
              ),
              const SizedBox(height: 28),
              PrimaryButton(
                label: 'Reset password',
                isLoading: _isLoading,
                onPressed: _isValid ? _resetPassword : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
