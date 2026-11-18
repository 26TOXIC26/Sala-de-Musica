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
import '../../shared/widgets/link_button.dart';
import '../../shared/widgets/primary_button.dart';
import 'account_page_frame.dart';

class VerifyEmailPage extends ConsumerStatefulWidget {
  const VerifyEmailPage({super.key, this.email});

  final String? email;

  @override
  ConsumerState<VerifyEmailPage> createState() => _VerifyEmailPageState();
}

class _VerifyEmailPageState extends ConsumerState<VerifyEmailPage>
    with WidgetsBindingObserver {
  String? _waitToken;

  bool _isResending = false;

  _Notice? _notice;

  int _secondsLeft = resendWaitSeconds;

  Timer? _ticker;

  Timer? _asker;

  AuthSession? _verified;

  Timer? _finisher;

  bool _isAsking = false;

  int _asked = 0;

  bool _inFront = true;

  bool get _waiting => _waitToken != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _waitToken = _secretOfThisEmail();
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

  String? _secretOfThisEmail() {
    final pending = ref.read(pendingVerificationProvider);
    if (pending == null || pending.email != widget.email) return null;
    return pending.waitToken;
  }

  bool get _canResend {
    return widget.email != null && _secondsLeft == 0 && !_isResending;
  }

  void _startCountdown() {
    _ticker?.cancel();
    _secondsLeft = resendWaitSeconds;
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) timer.cancel();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _inFront = true;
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

  void _scheduleAsk() {
    _asker?.cancel();
    if (!_waiting || !_inFront) return;
    _asker = Timer(_asked < fastAsks ? askEvery : askSlowlyEvery, _ask);
  }

  Future<void> _ask() async {
    final secret = _waitToken;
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
      if (!mounted) return;
      _questionFailed(ApiException.from(error));
      return;
    }
    _isAsking = false;

    if (!mounted) return;

    if (session == null) {
      if (_notice?.fromQuestion ?? false) setState(() => _notice = null);
      _scheduleAsk();
      return;
    }

    ref.read(pendingVerificationProvider.notifier).clear();
    setState(() {
      _waitToken = null;
      _verified = session;
    });
    _finisher = Timer(verifiedPause, _finish);
  }

  Future<void> _finish() async {
    final session = _verified;
    if (session == null) return;
    await ref.read(authControllerProvider.notifier).signIn(session);
    if (!mounted) return;
    context.go(AppRoutes.home);
  }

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
      _startCountdown();
    });
  }

  @override
  Widget build(BuildContext context) {
    final goodNews = _verified != null;
    return PopScope(
      canPop: !goodNews,
      child: Scaffold(
        body: SafeArea(
          child: AccountPageFrame(
            title: 'Verify email',
            onBack: goodNews ? null : () => context.go(AppRoutes.register),
            phoneTopGap: 60,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: goodNews
                  ? const [_VerifiedIntroduction()]
                  : _waitingContent(),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _waitingContent() {
    return [
      _Introduction(email: widget.email, waiting: _waiting),
      if (_notice != null) ...[
        const SizedBox(height: 28),
        AppBanner(kind: _notice!.kind, message: _notice!.message),
      ],
      const SizedBox(height: 28),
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
        showCountdown: widget.email != null && _secondsLeft > 0,
        onResend: _canResend ? _resend : null,
      ),
      const SizedBox(height: 28),
      const _DifferentEmailLink(),
    ];
  }
}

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

const int resendWaitSeconds = 30;

const Duration askEvery = Duration(seconds: 3);

const int fastAsks = 40;

const Duration askSlowlyEvery = Duration(seconds: 10);

const Duration verifiedPause = Duration(milliseconds: 1800);

String formatCountdown(int seconds) {
  final minutes = seconds ~/ 60;
  final rest = (seconds % 60).toString().padLeft(2, '0');
  return '$minutes:$rest';
}

class _Introduction extends StatelessWidget {
  const _Introduction({required this.email, required this.waiting});

  final String? email;
  final bool waiting;

  @override
  Widget build(BuildContext context) {
    final soft = AppText.body14.copyWith(color: AppColors.textSoft);
    final strong = AppText.body14Medium.copyWith(color: AppColors.textPrimary);

    return Column(
      children: [
        const _Badge(icon: 'assets/icons/mail.svg'),
        const SizedBox(height: 24),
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

class _Badge extends StatelessWidget {
  const _Badge({required this.icon});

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

class _VerifiedIntroduction extends StatelessWidget {
  const _VerifiedIntroduction();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const _Badge(icon: 'assets/icons/check_badge.svg'),
        const SizedBox(height: 24),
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
          'Taking you to Sala de Musica…',
          textAlign: TextAlign.center,
          style: AppText.body14.copyWith(color: AppColors.textSoft),
        ),
      ],
    );
  }
}

class _WaitingLine extends StatelessWidget {
  const _WaitingLine();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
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
        Flexible(
          child: Text(
            'Waiting for you to open the link…',
            textAlign: TextAlign.center,
            style: AppText.body14.copyWith(color: AppColors.textSoft),
          ),
        ),
      ],
    );
  }
}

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
        TextButton(
          onPressed: onResend,
          style: linkButtonStyle,
          child: const Text('Resend email'),
        ),
        const SizedBox(height: 6),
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
