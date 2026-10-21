import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../core/api/api_exception.dart';
import '../../data/auth_controller.dart';
import '../../data/auth_repository.dart';
import '../../data/auth_session.dart';
import '../../shared/widgets/app_banner.dart';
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
/// The look came in mini phase 1.8, and the real work in 1.10:
///
/// - The big button is pale until there is a code. A tap sends the code
///   (`POST auth/verify-email/`). If it is good, the email is verified **and the
///   user is signed in** (the backend gives the tokens), and the app opens Home.
///   If the backend says that the code is wrong or too old, the message shows
///   under the code field. Any other problem (no network...) shows in a banner.
/// - *Resend email* asks for a new email (`POST auth/resend-verification/`). It
///   is pale for 30 seconds, and the text under it counts down. The 30 seconds
///   start when the page opens, because the email was sent a moment ago, by
///   Register.
class VerifyEmailPage extends ConsumerStatefulWidget {
  const VerifyEmailPage({super.key, this.email});

  /// The email that the code was sent to. `null` when the page was opened
  /// without it (then the user cannot ask for a new email here).
  final String? email;

  @override
  ConsumerState<VerifyEmailPage> createState() => _VerifyEmailPageState();
}

class _VerifyEmailPageState extends ConsumerState<VerifyEmailPage> {
  /// Holds the text of the code field.
  final _code = TextEditingController();

  /// `true` while we wait for the backend to check the code.
  bool _isVerifying = false;

  /// `true` while we wait for the backend to send a new email.
  bool _isResending = false;

  /// What the backend says about the code (*wrong*, *too old*), shown under the
  /// field. `null` means: nothing to say.
  String? _codeProblem;

  /// A message in a banner under the introduction: a problem that is not about
  /// the code (no network...), or the good news that a new email was sent.
  _Notice? _notice;

  /// How many seconds before the user can ask for a new email.
  int _secondsLeft = resendWaitSeconds;

  /// Makes `_secondsLeft` smaller every second.
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    // The email was sent a moment ago (by Register), so the wait starts now.
    _startCountdown();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _code.dispose();
    super.dispose();
  }

  /// Is there something in the code field? (The spaces do not count.)
  bool get _hasCode => _code.text.trim().isNotEmpty;

  /// Can the user ask for a new email now?
  bool get _canResend {
    return widget.email != null &&
        _secondsLeft == 0 &&
        !_isResending &&
        !_isVerifying;
  }

  /// Starts the wait of 30 seconds again.
  void _startCountdown() {
    _ticker?.cancel();
    _secondsLeft = resendWaitSeconds;
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) timer.cancel();
    });
  }

  /// The user wrote in the code field: the old messages are not true any more,
  /// and the big button may change.
  void _onCodeChanged() {
    setState(() {
      _codeProblem = null;
      _notice = null;
    });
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
    _onCodeChanged();
  }

  /// What the big button does: sends the code to the backend.
  Future<void> _verify() async {
    // A second tap while we wait must not send it twice.
    if (_isVerifying || !_hasCode) return;

    setState(() {
      _isVerifying = true;
      _codeProblem = null;
      _notice = null;
    });

    final AuthSession session;
    try {
      session = await ref.read(authRepositoryProvider).verifyEmail(_code.text);
    } catch (error) {
      // The user may have left the page while we waited.
      if (!mounted) return;
      final problem = ApiException.from(error);
      setState(() {
        _isVerifying = false;
        if (problem.kind == ApiErrorKind.invalid) {
          // "Invalid verification token." or "...has expired.": it is about the
          // code, so it goes under the code.
          _codeProblem = problem.message;
        } else {
          _notice = _Notice.error(problem.message);
        }
      });
      return;
    }

    // The user may have left the page while we waited. Then we do nothing: the
    // email is verified, and they can log in as usual. (A page that is gone
    // cannot use `ref` any more.)
    if (!mounted) return;

    // The email is verified and the user is signed in: save the login.
    await ref.read(authControllerProvider.notifier).signIn(session);
    if (!mounted) return;
    context.go(AppRoutes.home);
  }

  /// What *Resend email* does: asks the backend for a new email.
  Future<void> _resend() async {
    final email = widget.email;
    if (email == null || !_canResend) return;

    setState(() {
      _isResending = true;
      _codeProblem = null;
      _notice = null;
    });

    try {
      await ref.read(authRepositoryProvider).resendVerification(email);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isResending = false;
        _notice = _Notice.error(ApiException.from(error).message);
      });
      return;
    }

    if (!mounted) return;
    setState(() {
      _isResending = false;
      _notice = const _Notice.success('A new email is on its way.');
      // Not again for 30 seconds.
      _startCountdown();
    });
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
                    // A banner sits under the introduction (like the banner of
                    // the Log in page of Figma sits under its title).
                    if (_notice != null) ...[
                      const SizedBox(height: 28),
                      AppBanner(kind: _notice!.kind, message: _notice!.message),
                    ],
                    const SizedBox(height: 28),
                    AppTextField(
                      controller: _code,
                      // The cursor is in the code field at once, so the user
                      // can paste (Figma draws the field with its cyan line).
                      autofocus: true,
                      // Pale while we wait for the backend.
                      enabled: !_isVerifying,
                      label: 'Verification code',
                      hintText: 'Enter your code',
                      errorText: _codeProblem,
                      actionLabel: 'Paste',
                      onActionPressed: _paste,
                      autocorrect: false,
                      textInputAction: TextInputAction.done,
                      onChanged: (_) => _onCodeChanged(),
                      // The *done* key does the same as the big button.
                      onSubmitted: (_) => _verify(),
                    ),
                    const SizedBox(height: 28),
                    // `onPressed: null` gives the pale look (Figma draws only
                    // the active button). `isLoading` shows a spinner and
                    // ignores taps while we wait for the backend.
                    PrimaryButton(
                      label: 'Verify email',
                      isLoading: _isVerifying,
                      onPressed: _hasCode ? _verify : null,
                    ),
                    const SizedBox(height: 28),
                    _ResendBlock(
                      secondsLeft: _secondsLeft,
                      // Without an email we cannot ask for a new one, so there
                      // is nothing to count.
                      showCountdown: widget.email != null && _secondsLeft > 0,
                      onResend: _canResend ? _resend : null,
                    ),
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

/// A message in a banner: its kind (error or good news) and its text.
class _Notice {
  const _Notice.error(this.message) : kind = AppBannerKind.error;
  const _Notice.success(this.message) : kind = AppBannerKind.success;

  final AppBannerKind kind;
  final String message;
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
/// Figma: the "Resend" frame, 6 pixels between its two texts. [onResend] is
/// `null` while the user cannot ask for a new email: the link is pale then.
class _ResendBlock extends StatelessWidget {
  const _ResendBlock({
    required this.secondsLeft,
    required this.showCountdown,
    required this.onResend,
  });

  final int secondsLeft;
  final bool showCountdown;
  final VoidCallback? onResend;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Figma: Body/12/Medium — 18 in cyan, as wide as its text.
        TextButton(
          onPressed: onResend,
          style: _linkStyle,
          child: const Text('Resend email'),
        ),
        const SizedBox(height: 6),
        // Figma: Body/12/Regular — 18 in the soft color. When there is nothing
        // to count, the place stays empty, so the page does not move.
        SizedBox(
          height: 18,
          child: showCountdown
              ? Text(
                  'You can resend in ${formatCountdown(secondsLeft)}.',
                  textAlign: TextAlign.center,
                  style: AppText.body12.copyWith(color: AppColors.textSoft),
                )
              : null,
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

/// The look of the small links of this page: cyan (pale when the link cannot
/// be used), Body/12/Medium — 18, and no space around (the button is exactly
/// as high as its text, 18 pixels).
final ButtonStyle _linkStyle = TextButton.styleFrom(
  foregroundColor: AppColors.accentCyan,
  disabledForegroundColor: AppColors.accentCyan.withValues(alpha: 0.4),
  textStyle: AppText.body12Medium,
  padding: EdgeInsets.zero,
  minimumSize: Size.zero,
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  splashFactory: NoSplash.splashFactory,
  visualDensity: VisualDensity.standard,
);
