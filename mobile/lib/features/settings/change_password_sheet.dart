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
import '../../shared/widgets/primary_button.dart';
import '../auth/form_input.dart';
import '../profile/my_profile_button.dart';

Future<bool?> showChangePasswordSheet(BuildContext context) {
  return showAppBottomSheet<bool>(
    context: context,
    builder: (context) => const ChangePasswordSheet(),
  );
}

class ChangePasswordSheet extends ConsumerStatefulWidget {
  const ChangePasswordSheet({super.key});

  @override
  ConsumerState<ChangePasswordSheet> createState() =>
      _ChangePasswordSheetState();
}

class _ChangePasswordSheetState extends ConsumerState<ChangePasswordSheet> {
  final _current = FormInput(currentPasswordError);
  final _new = FormInput(passwordError);
  late final _confirm = FormInput(
    (text) => confirmPasswordError(text, _new.controller.text),
  );

  bool _isLoading = false;

  String? _problemMessage;

  List<FormInput> get _inputs => [_current, _new, _confirm];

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

  void _onSubmitted(String text) {
    if (_isValid) _changePassword();
  }

  void _openProfile() {
    if (_isLoading) return;
    context.go(AppRoutes.profile);
  }

  Future<void> _changePassword() async {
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
          .read(changePasswordProvider)
          .run(
            currentPassword: _current.controller.text,
            newPassword: _new.controller.text,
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
      return;
    }

    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  void _showFieldProblems(ApiException problem) {
    final currentProblem = problem.fieldErrors['old_password'];
    final newProblem = problem.fieldErrors['new_password'];
    _current.serverError = currentProblem;
    _new.serverError = newProblem;
    if (currentProblem == null && newProblem == null) {
      _current.serverError = problem.message;
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isLoading,
      child: AppBottomSheet(
        title: 'Change password',
        minHeight: 644,
        trailing: MyProfileButton(onPressed: _openProfile),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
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
            if (_problemMessage != null) ...[
              AppBanner(kind: AppBannerKind.error, message: _problemMessage!),
              const SizedBox(height: 20),
            ],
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
