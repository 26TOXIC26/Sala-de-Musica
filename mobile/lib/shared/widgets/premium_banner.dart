import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import '../../data/my_profile_controller.dart';
import '../../data/plan.dart';
import 'app_banner.dart';

/// The banner that a Free user sees where they meet a Premium feature (bonus VI.3, *Free
/// subscription vs. Paid subscription*): the sentence of the backend (*Only Premium members can ...*)
/// and, under it, the action **Switch to Premium**.
///
/// The user meets it when a call is refused with `ApiException.premiumRequired` (a 403 with the code
/// `premium_required`): turning on *Only invited people can edit*, making a friend an *Editor*. The
/// page that made the call shows this banner **instead of** the red one, and gives [onSwitched]: when
/// the switch worked, the page makes the same call again, so the user does not have to do it twice.
///
/// There is no payment (a demo of the two offers). If the switch fails, the sentence of the problem
/// replaces the message (in the red look) and the action stays, so the user can try again.
class PremiumBanner extends ConsumerStatefulWidget {
  const PremiumBanner({
    super.key,
    required this.message,
    required this.onSwitched,
  });

  /// The sentence of the backend.
  final String message;

  /// Called once the user is on Premium (the page makes its call again).
  final VoidCallback onSwitched;

  @override
  ConsumerState<PremiumBanner> createState() => _PremiumBannerState();
}

class _PremiumBannerState extends ConsumerState<PremiumBanner> {
  bool _busy = false;
  String? _problem;

  Future<void> _switch() async {
    // A second tap while we wait must not send it twice.
    if (_busy) return;
    setState(() {
      _busy = true;
      _problem = null;
    });
    try {
      await ref.read(myProfileProvider.notifier).switchPlan(Plan.premium);
    } catch (error) {
      // (A banner that is gone cannot use `setState`: nothing to do.)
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
      // While the switch is on its way the link is not drawn (no second tap).
      linkLabel: 'Switch to Premium',
      onLinkPressed: _busy ? null : _switch,
    );
  }
}
