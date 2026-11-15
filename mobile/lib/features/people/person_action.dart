import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../core/api/api_exception.dart';
import '../../data/friends_data.dart';
import '../../shared/widgets/primary_button.dart';
import '../../shared/widgets/status_pill.dart';

/// What the page of another user offers under the name, by how the user stands
/// with that person ([Relation]):
///
/// - nothing yet: the big button *Add friend* (with the icon of a person and a
///   plus; it fills the width of the card, the pills do not),
/// - the user asked and the person did not answer yet: the pill *Request sent* with a
///   clock,
/// - the user asked and the person refused: the pill *Request declined* with an x (the
///   backend does not let the user ask again),
/// - the person asked the user: the big button *Accept*,
/// - friends: the green pill *Friends* (Figma `17:49266`).
///
/// A tap on a button calls [onAdd] or [onAccept]; while the call runs the button
/// shows its spinner and ignores taps, and a problem is told in a snack bar (the
/// button comes back).
class PersonAction extends StatefulWidget {
  const PersonAction({
    super.key,
    required this.relation,
    required this.onAdd,
    required this.onAccept,
  });

  final Relation relation;

  /// Asks the person to be a friend. It throws when it fails.
  final Future<void> Function() onAdd;

  /// Accepts the request of the person. It throws when it fails.
  final Future<void> Function() onAccept;

  @override
  State<PersonAction> createState() => _PersonActionState();
}

class _PersonActionState extends State<PersonAction> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() send) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await send();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ApiException.from(error).message)),
        );
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    switch (widget.relation) {
      case Relation.friends:
        return StatusPill.success(text: 'Friends');
      case Relation.requested:
        return const StatusPill(
          text: 'Request sent',
          background: AppColors.surfaceChip,
          color: AppColors.textSoft,
          leading: StatusPillIcon(
            'assets/icons/clock_3_12.svg',
            AppColors.textSoft,
          ),
        );
      case Relation.declined:
        return const StatusPill(
          text: 'Request declined',
          background: AppColors.surfaceError,
          color: AppColors.textError,
          leading: StatusPillIcon('assets/icons/x.svg', AppColors.textError),
        );
      case Relation.asked:
        return PrimaryButton(
          label: 'Accept',
          isLoading: _busy,
          onPressed: () => _run(widget.onAccept),
        );
      case Relation.none:
        return PrimaryButton(
          label: 'Add friend',
          iconAsset: 'assets/icons/user_round_plus.svg',
          isLoading: _busy,
          onPressed: () => _run(widget.onAdd),
        );
    }
  }
}
