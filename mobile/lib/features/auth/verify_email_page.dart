import 'dart:async';

import 'package:flutter/material.dart';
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
import '../../data/pending_verification.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/link_button.dart';
import '../../shared/widgets/primary_button.dart';

/// The Verify email page: the backend sent an email with a link, and this page waits
/// for the user to open it.
///
/// Figma: "Music Room — Verify email" (`17:48746`), **without** the code field, the
/// *Verify email* button and *Paste* (decision D6 in `plan.md`: the user does not copy a
/// code, the page goes on by itself).
///
/// The email comes from the address of the page (`/verify-email?email=...`). The secret
/// that lets this phone go on comes from [pendingVerificationProvider]: Register (or Log
/// in, for an email that is not verified yet) put it there.
///
/// The look came in mini phase 1.8, the real work in 1.10, and the wait for the link
/// replaced the code field on 2026-10-29:
///
/// - **With the secret** the page waits. It asks the backend every 3 seconds
///   (`POST auth/verification-status/`), and at once when the app comes back to the
///   front (the user may have opened the link in a browser or in their email app).
///   While the user is away, in the background, it does not ask. When the user opens
///   the link, the email is verified **and the user is signed in** (the backend gives
///   the login). The page then shows the good news, *Email verified* (the same page as
///   the one that the browser shows after the link: a round badge with a check mark),
///   for [verifiedPause], and the app opens Home. If the backend cannot be reached, a
///   banner says so, and goes when the next question works.
/// - **Without the secret** (the page was loaded again in a browser, the backend is an
///   older one, or the secret is too old or already used) the page cannot go on by
///   itself: it says to open the link and then log in, with a *Log in* button.
/// - *Resend email* asks for a new email (`POST auth/resend-verification/`). It is pale
///   for 30 seconds, and the text under it counts down. The 30 seconds start when the
///   page opens, because the email was sent a moment ago, by Register. The secret stays
///   good: the page goes on when the new link is opened.
class VerifyEmailPage extends ConsumerStatefulWidget {
  const VerifyEmailPage({super.key, this.email});

  /// The email that the link was sent to. `null` when the page was opened without it
  /// (then the user cannot ask for a new email here).
  final String? email;

  @override
  ConsumerState<VerifyEmailPage> createState() => _VerifyEmailPageState();
}

class _VerifyEmailPageState extends ConsumerState<VerifyEmailPage>
    with WidgetsBindingObserver {
  /// The secret of this phone, to ask if the link was opened. `null`: the page cannot go
  /// on by itself (see the class comment).
  String? _waitToken;

  /// `true` while we wait for the backend to send a new email.
  bool _isResending = false;

  /// A message in a banner under the introduction: the good news that a new email was
  /// sent, a problem (no network...), or the news that the page cannot go on by itself.
  _Notice? _notice;

  /// How many seconds before the user can ask for a new email.
  int _secondsLeft = resendWaitSeconds;

  /// Makes `_secondsLeft` smaller every second.
  Timer? _ticker;

  /// Asks the backend again after a few seconds (see [_scheduleAsk]).
  Timer? _asker;

  /// The login that the backend gave when the link was opened. While it is here the page
  /// shows the good news. It is saved, and the user signed in, when [verifiedPause] is
  /// over: the sign in sends the user away from this page (the guard of the router), so
  /// it must come after the good news was shown. (If the app is closed in these two
  /// seconds, the email is verified and the user only has to log in.)
  AuthSession? _verified;

  /// Waits [verifiedPause], then signs the user in (see [_finish]).
  Timer? _finisher;

  /// `true` while a question is on its way, so two never run together.
  bool _isAsking = false;

  /// How many questions were asked. After [fastAsks] the page asks less often.
  int _asked = 0;

  /// `false` while the app is in the background: the page does not ask then.
  bool _inFront = true;

  /// Is the page waiting for the link (it has the secret)?
  bool get _waiting => _waitToken != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _waitToken = _secretOfThisEmail();
    // The email was sent a moment ago (by Register), so the wait starts now.
    _startCountdown();
    _scheduleAsk();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    _asker?.cancel();
    _finisher?.cancel();
    super.dispose();
  }

  /// The secret that Register (or Log in) made for the email of this page. A secret
  /// belongs to one email, so the one of another email is not used.
  String? _secretOfThisEmail() {
    final pending = ref.read(pendingVerificationProvider);
    if (pending == null || pending.email != widget.email) return null;
    return pending.waitToken;
  }

  /// Can the user ask for a new email now?
  bool get _canResend {
    return widget.email != null && _secondsLeft == 0 && !_isResending;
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

  /// The app goes to the background (the user opens their email app or a browser) or
  /// comes back.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _inFront = true;
        // The user may have opened the link while they were away: ask at once, so the
        // page goes on the moment they come back. (The question starts the next wait
        // when it ends.)
        _asker?.cancel();
        _ask();
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        _inFront = false;
        _asker?.cancel();
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        break;
    }
  }

  /// Plans the next question to the backend: every [askEvery] seconds, and every
  /// [askSlowlyEvery] seconds after [fastAsks] questions (about 2 minutes). It plans
  /// nothing when the page has no secret, or the app is in the background.
  void _scheduleAsk() {
    _asker?.cancel();
    if (!_waiting || !_inFront) return;
    _asker = Timer(_asked < fastAsks ? askEvery : askSlowlyEvery, _ask);
  }

  /// Asks the backend if the user opened the link. When they did, the user is signed in
  /// and the app opens Home.
  Future<void> _ask() async {
    final secret = _waitToken;
    // A second question while one is on its way would only repeat it.
    if (secret == null || _isAsking) return;
    _isAsking = true;
    _asked++;

    final AuthSession? session;
    try {
      session = await ref
          .read(authRepositoryProvider)
          .checkVerification(secret);
    } catch (error) {
      _isAsking = false;
      // The user may have left the page while we waited.
      if (!mounted) return;
      _questionFailed(ApiException.from(error));
      return;
    }
    _isAsking = false;

    // The user may have left the page while we waited. Then we do nothing: the email is
    // verified, and they can log in as usual. (A page that is gone cannot use `ref`.)
    if (!mounted) return;

    if (session == null) {
      // Not yet. A banner about the network is old news now.
      if (_notice?.fromQuestion ?? false) setState(() => _notice = null);
      _scheduleAsk();
      return;
    }

    // The link was opened: the email is verified and the backend gave the login. The
    // secret is used up, so it is forgotten (and without it the page asks nothing
    // more). It shows the good news now, and signs the user in when [verifiedPause] is
    // over.
    ref.read(pendingVerificationProvider.notifier).clear();
    setState(() {
      _waitToken = null;
      _verified = session;
    });
    _finisher = Timer(verifiedPause, _finish);
  }

  /// The good news was shown: saves the login, signs the user in, and opens Home.
  Future<void> _finish() async {
    final session = _verified;
    if (session == null) return;
    await ref.read(authControllerProvider.notifier).signIn(session);
    if (!mounted) return;
    context.go(AppRoutes.home);
  }

  /// A question had no answer. A *400* means that the secret is dead (unknown, used, or
  /// older than 24 hours): the page cannot go on by itself any more, so it says so. Any
  /// other problem is probably a moment, so the page asks again (and says so in a banner,
  /// except for *too many tries*, which the next question will not meet).
  void _questionFailed(ApiException problem) {
    if (problem.kind == ApiErrorKind.invalid) {
      _asker?.cancel();
      ref.read(pendingVerificationProvider.notifier).clear();
      setState(() {
        _waitToken = null;
        _notice = const _Notice.info(
          'This page cannot go on by itself any more. Open the link in the '
          'email, then log in.',
        );
      });
      return;
    }
    if (problem.kind != ApiErrorKind.tooManyRequests) {
      setState(
        () => _notice = _Notice.error(problem.message, fromQuestion: true),
      );
    }
    _scheduleAsk();
  }

  /// What *Resend email* does: asks the backend for a new email.
  Future<void> _resend() async {
    final email = widget.email;
    if (email == null || !_canResend) return;

    setState(() {
      _isResending = true;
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
    final goodNews = _verified != null;
    // While the good news is on the screen the user is on the way in, and the back
    // button does nothing: it would close the app before the login is saved.
    return PopScope(
      canPop: !goodNews,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              // Figma: the Top bar, with the back arrow and no profile button.
              // The user has no account to go back to, so the arrow leads to
              // Register (where the email can be written again). The good news
              // has no arrow.
              AppTopBar(
                title: 'Verify email',
                onBack: goodNews ? null : () => context.go(AppRoutes.register),
              ),
              Expanded(
                child: SingleChildScrollView(
                  // Figma: 60 pixels under the top bar, 28 pixels between the
                  // groups.
                  padding: const EdgeInsets.fromLTRB(20, 60, 20, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: goodNews
                        ? const [_VerifiedIntroduction()]
                        : _waitingContent(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// What the page shows while it waits for the link, or when it cannot go on by itself.
  List<Widget> _waitingContent() {
    return [
      _Introduction(email: widget.email, waiting: _waiting),
      // A banner sits under the introduction (like the banner of the Log in
      // page of Figma sits under its title).
      if (_notice != null) ...[
        const SizedBox(height: 28),
        AppBanner(kind: _notice!.kind, message: _notice!.message),
      ],
      const SizedBox(height: 28),
      // The page waits (a line with a spinner), or it cannot go on by itself
      // (the user logs in after the link).
      if (_waiting)
        const _WaitingLine()
      else
        PrimaryButton(
          label: 'Log in',
          onPressed: () => context.go(AppRoutes.login),
        ),
      const SizedBox(height: 28),
      _ResendBlock(
        secondsLeft: _secondsLeft,
        // Without an email we cannot ask for a new one, so there is nothing
        // to count.
        showCountdown: widget.email != null && _secondsLeft > 0,
        onResend: _canResend ? _resend : null,
      ),
      const SizedBox(height: 28),
      const _DifferentEmailLink(),
    ];
  }
}

/// A message in a banner: its kind, its text, and whether it is about a question to
/// the backend (such a banner goes by itself when the next question works).
class _Notice {
  const _Notice.error(this.message, {this.fromQuestion = false})
    : kind = AppBannerKind.error;
  const _Notice.success(this.message)
    : kind = AppBannerKind.success,
      fromQuestion = false;
  const _Notice.info(this.message)
    : kind = AppBannerKind.info,
      fromQuestion = false;

  final AppBannerKind kind;
  final String message;
  final bool fromQuestion;
}

/// How long the user must wait before the email can be sent again.
const int resendWaitSeconds = 30;

/// How often the page asks the backend if the link was opened.
const Duration askEvery = Duration(seconds: 3);

/// After this many questions (about 2 minutes) the page asks less often, so a phone
/// that stays on this page for hours does not keep the backend busy.
const int fastAsks = 40;

/// How often the page asks after [fastAsks] questions.
const Duration askSlowlyEvery = Duration(seconds: 10);

/// How long the page shows the good news (*Email verified*) before it signs the user in
/// and opens Home: long enough to read it, short enough not to be in the way.
const Duration verifiedPause = Duration(milliseconds: 1800);

/// Writes a number of seconds like a clock: `30` is `0:30`, `75` is `1:15`.
String formatCountdown(int seconds) {
  final minutes = seconds ~/ 60;
  final rest = (seconds % 60).toString().padLeft(2, '0');
  return '$minutes:$rest';
}

/// The round mail badge, the title and the text with the email.
///
/// Figma: the "Verification introduction" frame, 24 pixels between its parts. The text
/// of Figma speaks of a code; here it speaks of the link ([waiting]: the page goes on by
/// itself, or the user must log in after the link).
class _Introduction extends StatelessWidget {
  const _Introduction({required this.email, required this.waiting});

  final String? email;
  final bool waiting;

  @override
  Widget build(BuildContext context) {
    final soft = AppText.body14.copyWith(color: AppColors.textSoft);
    // The email is a little stronger than the rest of the text.
    final strong = AppText.body14Medium.copyWith(color: AppColors.textPrimary);

    return Column(
      children: [
        // Figma: a dark circle of 96, with a mail icon of 40 in cyan.
        const _Badge(icon: 'assets/icons/mail.svg'),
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
              const TextSpan(text: 'We sent a verification link to '),
              TextSpan(text: '${email ?? 'your email'}.', style: strong),
              TextSpan(
                text: waiting
                    ? ' Open the link in the email: this page goes on by '
                          'itself.'
                    : ' Open the link in the email, then log in.',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The round badge: a dark circle of 96 with an icon of 40 in cyan. The Verify email page
/// has the mail in it, and the good news has the check mark: the badge stays in the same
/// place, and only the icon changes.
class _Badge extends StatelessWidget {
  const _Badge({required this.icon});

  /// The SVG file in `assets/icons`.
  final String icon;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.surfaceChip,
      ),
      child: SizedBox(
        width: 96,
        height: 96,
        child: Center(
          child: SvgPicture.asset(
            icon,
            colorFilter: const ColorFilter.mode(
              AppColors.actionPrimary,
              BlendMode.srcIn,
            ),
          ),
        ),
      ),
    );
  }
}

/// The good news: the badge with a check mark, the title *Email verified*, and a line
/// that says what comes next. The page that the browser shows after the link looks the
/// same (a round badge with a check mark, *Email verified*).
class _VerifiedIntroduction extends StatelessWidget {
  const _VerifiedIntroduction();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const _Badge(icon: 'assets/icons/check_badge.svg'),
        const SizedBox(height: 24),
        // The page changes by itself, so a screen reader must say the title when it
        // comes. Title/28/SemiBold, and the word "verified" in the italic style and
        // the cyan color, like "inbox." on the page before.
        Semantics(
          liveRegion: true,
          child: Text.rich(
            textAlign: TextAlign.center,
            TextSpan(
              style: AppText.title28,
              children: [
                const TextSpan(text: 'Email '),
                TextSpan(
                  text: 'verified',
                  style: AppText.title28Italic.copyWith(
                    color: AppColors.actionPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'Taking you to Music Room…',
          textAlign: TextAlign.center,
          style: AppText.body14.copyWith(color: AppColors.textSoft),
        ),
      ],
    );
  }
}

/// The line that says the page waits: a small spinner and a sentence.
class _WaitingLine extends StatelessWidget {
  const _WaitingLine();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // The spinner is only a picture: the sentence next to it says it all.
        const ExcludeSemantics(
          child: SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.accentCyan,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          'Waiting for you to open the link…',
          style: AppText.body14.copyWith(color: AppColors.textSoft),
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
          style: linkButtonStyle,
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
        style: linkButtonStyle,
        child: const Text('Use a different email'),
      ),
    );
  }
}
