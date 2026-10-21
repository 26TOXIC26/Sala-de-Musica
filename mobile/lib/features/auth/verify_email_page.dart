import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/primary_button.dart';

/// The Verify email page: the backend sent an email with a code, and the user
/// types (or pastes) it here.
///
/// Figma: "Music Room — Verify email" (`17:48746`).
///
/// The email comes from the address of the page (`/verify-email?email=...`).
///
/// This is only the look (mini phase 1.8). Sending the code and the countdown
/// of the *Resend* link come in 1.10, so the big button and *Resend email* do
/// nothing yet, and the countdown stays at 0:30.
class VerifyEmailPage extends StatefulWidget {
  const VerifyEmailPage({super.key, this.email});

  /// The email that the code was sent to. `null` when the page was opened
  /// without it.
  final String? email;

  @override
  State<VerifyEmailPage> createState() => _VerifyEmailPageState();
}

class _VerifyEmailPageState extends State<VerifyEmailPage> {
  /// Holds the text of the code field.
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  /// The *Paste* action: puts the text of the clipboard in the code field.
  Future<void> _paste() async {
    final ClipboardData? data;
    try {
      data = await Clipboard.getData(Clipboard.kTextPlain);
    } catch (_) {
      // A browser can refuse to give the clipboard. The user can still paste
      // with the menu of the system, so there is nothing more to do.
      return;
    }
    final text = data?.text?.trim();
    if (!mounted || text == null || text.isEmpty) return;

    // The cursor goes to the end of the text, like after a normal paste.
    _code.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Figma: the Top bar, with the back arrow and no profile button.
            // The user has no account to go back to, so the arrow leads to
            // Register (where the email can be written again).
            AppTopBar(
              title: 'Verify email',
              onBack: () => context.go(AppRoutes.register),
            ),
            Expanded(
              child: SingleChildScrollView(
                // Figma: 60 pixels under the top bar, 28 pixels between the
                // groups.
                padding: const EdgeInsets.fromLTRB(20, 60, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Introduction(email: widget.email),
                    const SizedBox(height: 28),
                    AppTextField(
                      controller: _code,
                      // The cursor is in the code field at once, so the user
                      // can paste (Figma draws the field with its cyan line).
                      autofocus: true,
                      label: 'Verification code',
                      hintText: 'Enter your code',
                      actionLabel: 'Paste',
                      onActionPressed: _paste,
                      autocorrect: false,
                      textInputAction: TextInputAction.done,
                    ),
                    const SizedBox(height: 28),
                    // Mini phase 1.10 gives the big button its work.
                    PrimaryButton(label: 'Verify email', onPressed: () {}),
                    const SizedBox(height: 28),
                    const _ResendBlock(secondsLeft: resendWaitSeconds),
                    const SizedBox(height: 28),
                    const _DifferentEmailLink(),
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

/// How long the user must wait before the email can be sent again.
const int resendWaitSeconds = 30;

/// Writes a number of seconds like a clock: `30` is `0:30`, `75` is `1:15`.
String formatCountdown(int seconds) {
  final minutes = seconds ~/ 60;
  final rest = (seconds % 60).toString().padLeft(2, '0');
  return '$minutes:$rest';
}

/// The round mail badge, the title and the text with the email.
///
/// Figma: the "Verification introduction" frame, 24 pixels between its parts.
class _Introduction extends StatelessWidget {
  const _Introduction({required this.email});

  final String? email;

  @override
  Widget build(BuildContext context) {
    final soft = AppText.body14.copyWith(color: AppColors.textSoft);
    // The email is a little stronger than the rest of the text.
    final strong = AppText.body14Medium.copyWith(color: AppColors.textPrimary);

    return Column(
      children: [
        // Figma: a dark circle of 96, with a mail icon of 40 in cyan.
        DecoratedBox(
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.surfaceChip,
          ),
          child: SizedBox(
            width: 96,
            height: 96,
            child: Center(
              child: SvgPicture.asset(
                'assets/icons/mail.svg',
                colorFilter: const ColorFilter.mode(
                  AppColors.actionPrimary,
                  BlendMode.srcIn,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        // Figma: Title/28/SemiBold, and the word "inbox." in the italic style
        // and the cyan color.
        Text.rich(
          textAlign: TextAlign.center,
          TextSpan(
            style: AppText.title28,
            children: [
              const TextSpan(text: 'Check your '),
              TextSpan(
                text: 'inbox.',
                style: AppText.title28Italic.copyWith(
                  color: AppColors.actionPrimary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        // Figma: Body/14/Regular — 22 in the soft color, and the email in the
        // Medium weight and the main color.
        Text.rich(
          textAlign: TextAlign.center,
          TextSpan(
            style: soft,
            children: [
              const TextSpan(text: 'We sent a verification code to '),
              TextSpan(text: '${email ?? 'your email'}.', style: strong),
              const TextSpan(
                text: ' Copy the code from the email and paste it here.',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The link *Resend email* and the text under it that says how long to wait.
///
/// Figma: the "Resend" frame, 6 pixels between its two texts. For now the link
/// does nothing and the countdown does not move (mini phase 1.10).
class _ResendBlock extends StatelessWidget {
  const _ResendBlock({required this.secondsLeft});

  final int secondsLeft;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Figma: Body/12/Medium — 18 in cyan, as wide as its text.
        TextButton(
          onPressed: () {},
          style: _linkStyle,
          child: const Text('Resend email'),
        ),
        const SizedBox(height: 6),
        // Figma: Body/12/Regular — 18 in the soft color.
        Text(
          'You can resend in ${formatCountdown(secondsLeft)}.',
          textAlign: TextAlign.center,
          style: AppText.body12.copyWith(color: AppColors.textSoft),
        ),
      ],
    );
  }
}

/// The link *Use a different email*: back to Register.
class _DifferentEmailLink extends StatelessWidget {
  const _DifferentEmailLink();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: TextButton(
        onPressed: () => context.go(AppRoutes.register),
        style: _linkStyle,
        child: const Text('Use a different email'),
      ),
    );
  }
}

/// The look of the small links of this page: cyan, Body/12/Medium — 18, and no
/// space around (the button is exactly as high as its text, 18 pixels).
final ButtonStyle _linkStyle = TextButton.styleFrom(
  foregroundColor: AppColors.accentCyan,
  textStyle: AppText.body12Medium,
  padding: EdgeInsets.zero,
  minimumSize: Size.zero,
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  splashFactory: NoSplash.splashFactory,
  visualDensity: VisualDensity.standard,
);
