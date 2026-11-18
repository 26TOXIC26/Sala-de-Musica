import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import '../../data/my_profile_controller.dart';
import '../../data/plan.dart';
import 'app_banner.dart';

class PremiumBanner extends ConsumerStatefulWidget {
  const PremiumBanner({
    super.key,
    required this.message,
    required this.onSwitched,
  });

  final String message;

  final VoidCallback onSwitched;

  @override
  ConsumerState<PremiumBanner> createState() => _PremiumBannerState();
}

class _PremiumBannerState extends ConsumerState<PremiumBanner> {
  bool _busy = false;
  String? _problem;

  Future<void> _switch() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _problem = null;
    });
    try {
      await ref.read(myProfileProvider.notifier).switchPlan(Plan.premium);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _problem = ApiException.from(error).message;
      });
      return;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    widget.onSwitched();
  }

  @override
  Widget build(BuildContext context) {
    return AppBanner(
      kind: _problem == null ? AppBannerKind.info : AppBannerKind.error,
      message: _problem ?? widget.message,
      linkLabel: 'Switch to Premium',
      onLinkPressed: _busy ? null : _switch,
    );
  }
}
