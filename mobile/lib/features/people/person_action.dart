import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../core/api/api_exception.dart';
import '../../data/friends_data.dart';
import '../../shared/widgets/primary_button.dart';
import '../../shared/widgets/status_pill.dart';

class PersonAction extends StatefulWidget {
  const PersonAction({
    super.key,
    required this.relation,
    required this.onAdd,
    required this.onAccept,
  });

  final Relation relation;

  final Future<void> Function() onAdd;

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
