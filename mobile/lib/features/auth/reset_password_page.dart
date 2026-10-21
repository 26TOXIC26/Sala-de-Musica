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
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/page_introduction.dart';
import '../../shared/widgets/primary_button.dart';
import 'form_input.dart';

/// The Reset password page: the user writes the code from the email and a new
/// password (twice), and the backend changes the password.
///
/// Figma: "Music Room — Reset password" (`17:48821`). A good reset opens the
/// *Password updated* page (`17:48854`).
///
/// - The code is the *Token* of the email that Forgot password sent. *Paste*
///   takes it from the clipboard.
/// - The big button is pale until the 3 values are fine: a code is written, the
///   password has 8 characters, and the second password is the same.
/// - A tap sends them (`POST auth/reset-password/`). The backend uses the code
///   once, so a second try with the same code is refused.
/// - A code that the backend refuses (*Invalid reset token.*, *Password reset
///   token expired.*) shows under the code field. Any other problem (no network,
///   a crash) shows an error banner.
class ResetPasswordPage extends ConsumerStatefulWidget {
  const ResetPasswordPage({super.key});

  @override
  ConsumerState<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends ConsumerState<ResetPasswordPage> {
  // The 3 fields, each with its rule (the rules are in `field_rules.dart`). The
  // second password is compared with the first one, so its rule is read when it
  // is used (`late`).
  final _code = FormInput(resetCodeError);
  final _password = FormInput(passwordError);
  late final _confirm = FormInput(
    (text) => confirmPasswordError(text, _password.controller.text),
  );

  /// Moves the page up and down. We need it to go back to the top when a banner
  /// shows.
  final _scroll = ScrollController();

  /// `true` while we wait for the answer of the backend.
  bool _isLoading = false;

  /// The sentence of a problem that is not about a field (no network...). It
  /// shows in an error banner.
  String? _problemMessage;

  List<FormInput> get _inputs => [_code, _password, _confirm];

  /// Can the user press the big button? Only when the 3 values are fine.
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
    // The user left the field. From now on it shows its message (if it has one).
    // `mounted` is false when the page is closing: then there is nothing to draw.
    if (mounted && !input.focusNode.hasFocus && !input.left) {
      setState(() => input.left = true);
    }
  }

  /// The user wrote in a field: the banner and the messages of the backend are
  /// not true any more, and the big button may change.
  void _onChanged() {
    setState(() {
      _problemMessage = null;
      for (final input in _inputs) {
        input.serverError = null;
      }
    });
  }

  /// The *Paste* action: puts the text of the clipboard in the code field.
  Future<void> _paste() async {
    final text = await readClipboardText();
    // The user may have left the page while we waited for the clipboard.
    if (!mounted || text == null) return;

    // The cursor goes to the end of the text, like after a normal paste.
    _code.controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    _onChanged();
  }

  /// The user pressed *done* (or Enter) in the last field. It is the same as the
  /// big button, but only when the 3 values are fine.
  void _onSubmitted(String text) {
    if (_isValid) _resetPassword();
  }

  /// What the big button does: sends the code and the new password.
  Future<void> _resetPassword() async {
    // A second tap (or the keyboard) while we wait must not send it twice.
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
      // The user may have left the page while we waited. Then we do nothing:
      // the answer is not for anybody. (A page that is gone cannot use `ref`.)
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

    // The password is changed. The user may have left the page while we waited:
    // then there is nothing to open.
    if (!mounted) return;
    context.go(AppRoutes.passwordUpdated);
  }

  /// Puts what the backend refused under the right field.
  void _showFieldProblems(ApiException problem) {
    final codeProblem = problem.fieldErrors['token'];
    final passwordProblem = problem.fieldErrors['new_password'];
    _code.serverError = codeProblem;
    _password.serverError = passwordProblem;
    if (codeProblem == null && passwordProblem == null) {
      // `{"error": "Invalid reset token."}` or `"...token expired."`: it is
      // about the code, so it goes under the code.
      _code.serverError = problem.message;
    }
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
            // user came from the Forgot password page.
            AppTopBar(
              title: 'Reset password',
              onBack: () => context.go(AppRoutes.forgotPassword),
            ),
            Expanded(
              child: SingleChildScrollView(
                controller: _scroll,
                // Figma: 48 pixels under the top bar, 28 pixels between the
                // title and the fields, and 20 pixels between the fields.
                padding: const EdgeInsets.fromLTRB(20, 48, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const PageIntroduction(title: 'A fresh ', accent: 'start'),
                    const SizedBox(height: 28),
                    // The banner sits between the title and the fields.
                    if (_problemMessage != null) ...[
                      AppBanner(
                        kind: AppBannerKind.error,
                        message: _problemMessage!,
                      ),
                      const SizedBox(height: 28),
                    ],
                    // While we wait for the backend the fields are pale.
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
                      // The message takes the place of this helper.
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
                    // `onPressed: null` gives the pale look (Figma draws only
                    // the active button). `isLoading` shows a spinner and
                    // ignores taps while we wait for the backend.
                    PrimaryButton(
                      label: 'Reset password',
                      isLoading: _isLoading,
                      onPressed: _isValid ? _resetPassword : null,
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
}
