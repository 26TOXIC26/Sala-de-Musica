import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../core/api/api_exception.dart';
import '../../core/validation/field_rules.dart';
import '../../data/change_password.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/primary_button.dart';
import '../auth/form_input.dart';

/// Opens the Change password sheet over the page. It gives back `true` when the
/// password was changed, and `null` when the user closed the sheet.
Future<bool?> showChangePasswordSheet(BuildContext context) {
  return showAppBottomSheet<bool>(
    context: context,
    builder: (context) => const ChangePasswordSheet(),
  );
}

/// The Change password sheet: the user writes the current password and a new one
/// (twice), and the backend changes the password.
///
/// Figma: "Music Room — Change password (sheet)" (`17:49383`). It opens from the
/// row *Change password* of the Security card in Settings.
///
/// - The big button is pale until the 3 values are fine: the current password is
///   written, the new one has 8 characters, and the second one is the same.
/// - A tap sends them (`POST auth/change-password/`). A good answer closes the
///   sheet with `true` (the Settings page then says *Password updated.*). The
///   user stays logged in.
/// - A wrong current password (*Incorrect current password.*) shows under the
///   first field. Any other problem (no network, a crash) shows an error banner
///   between the fields and the button.
/// - While we wait for the backend, the sheet cannot be closed with the dimmed
///   page or the back button, and the fields are pale.
class ChangePasswordSheet extends ConsumerStatefulWidget {
  const ChangePasswordSheet({super.key});

  @override
  ConsumerState<ChangePasswordSheet> createState() =>
      _ChangePasswordSheetState();
}

class _ChangePasswordSheetState extends ConsumerState<ChangePasswordSheet> {
  // The 3 fields, each with its rule (the rules are in `field_rules.dart`). The
  // second new password is compared with the first one, so its rule is read when
  // it is used (`late`).
  final _current = FormInput(currentPasswordError);
  final _new = FormInput(passwordError);
  late final _confirm = FormInput(
    (text) => confirmPasswordError(text, _new.controller.text),
  );

  /// `true` while we wait for the answer of the backend.
  bool _isLoading = false;

  /// The sentence of a problem that is not about a field (no network...). It
  /// shows in an error banner.
  String? _problemMessage;

  List<FormInput> get _inputs => [_current, _new, _confirm];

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
    super.dispose();
  }

  void _onFocusChanged(FormInput input) {
    // The user left the field. From now on it shows its message (if it has one).
    // `mounted` is false when the sheet is closing: then there is nothing to draw.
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

  /// The user pressed *done* (or Enter) in the last field. It is the same as the
  /// big button, but only when the 3 values are fine.
  void _onSubmitted(String text) {
    if (_isValid) _changePassword();
  }

  /// The profile button of the top bar: opens the Profile tab (like the same
  /// button of the Settings page). The router replaces the Settings page, and the
  /// sheet that was opened over it goes away with it.
  void _openProfile() {
    // The same rule as for the back button: nothing while we wait.
    if (_isLoading) return;
    context.go(AppRoutes.profile);
  }

  /// What the big button does: sends the two passwords.
  Future<void> _changePassword() async {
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
      // The new login of this phone is saved even if the sheet is closed while
      // we wait (see `ChangePassword`).
      await ref
          .read(changePasswordProvider)
          .run(
            currentPassword: _current.controller.text,
            newPassword: _new.controller.text,
          );
    } catch (error) {
      // The user may have closed the sheet while we waited (a swipe down). Then
      // we do nothing: the answer is not for anybody. (A sheet that is gone
      // cannot use `ref`.)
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
      return;
    }

    // The password is changed. If the sheet was closed while we waited, there is
    // nothing to close.
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  /// Puts what the backend refused under the right field.
  void _showFieldProblems(ApiException problem) {
    final currentProblem = problem.fieldErrors['old_password'];
    final newProblem = problem.fieldErrors['new_password'];
    _current.serverError = currentProblem;
    _new.serverError = newProblem;
    if (currentProblem == null && newProblem == null) {
      // `{"error": "Incorrect current password."}`: it is about the current
      // password, so it goes under that field.
      _current.serverError = problem.message;
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // The dimmed page and the back button do nothing while we wait.
      canPop: !_isLoading,
      child: AppBottomSheet(
        title: 'Change password',
        // Figma: the sheet is 644 high at least.
        minHeight: 644,
        trailing: TopBarProfileButton(onPressed: _openProfile),
        // Figma: 20 pixels between the fields, 28 above the button.
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // While we wait for the backend the fields are pale.
            AppTextField(
              controller: _current.controller,
              focusNode: _current.focusNode,
              enabled: !_isLoading,
              label: 'Current password',
              hintText: 'Enter current password',
              errorText: _current.message,
              isPassword: true,
              textInputAction: TextInputAction.next,
              onChanged: (_) => _onChanged(),
            ),
            const SizedBox(height: 20),
            AppTextField(
              controller: _new.controller,
              focusNode: _new.focusNode,
              enabled: !_isLoading,
              label: 'New password',
              hintText: 'Create a password',
              // The message takes the place of this helper.
              helperText: 'At least 8 characters',
              errorText: _new.message,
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
              hintText: 'Re-enter new password',
              errorText: _confirm.message,
              isPassword: true,
              textInputAction: TextInputAction.done,
              onChanged: (_) => _onChanged(),
              onSubmitted: _onSubmitted,
            ),
            const SizedBox(height: 28),
            // Figma has no banner in this sheet. Ours sits right above the
            // button, so it is in sight when the user has just pressed it (the
            // sheet scrolls on a small screen).
            if (_problemMessage != null) ...[
              AppBanner(kind: AppBannerKind.error, message: _problemMessage!),
              const SizedBox(height: 20),
            ],
            // `onPressed: null` gives the pale look (Figma draws only the active
            // button). `isLoading` shows a spinner and ignores taps while we
            // wait for the backend.
            PrimaryButton(
              label: 'Update password',
              isLoading: _isLoading,
              onPressed: _isValid ? _changePassword : null,
            ),
          ],
        ),
      ),
    );
  }
}
