import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../core/api/api_exception.dart';
import '../../data/device.dart';
import '../../data/devices_controller.dart';
import '../../data/friends_controller.dart';
import '../../data/person.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_segmented_control.dart';
import '../../shared/widgets/list_states.dart';
import '../../shared/widgets/primary_button.dart';
import '../events/invite_friend_row.dart';

/// Opens the sheet *Delegate Control* for [device] and waits until it is closed. Gives
/// `true` when a friend got the control.
Future<bool?> showDelegateSheet(BuildContext context, Device device) {
  return showAppBottomSheet<bool>(
    context: context,
    builder: (context) => DelegateSheet(device: device),
  );
}

/// The sheet *Delegate Control* (not drawn in Figma: it is made of the parts of the
/// sheet *Invite friends*): what the friend may do (three choices), the friends of the
/// user (one of them is chosen), and *Give control* at the bottom.
///
/// - What the friend may do starts on *Play & pause*, the smallest control.
/// - A friend who has the control already shows it under the choices: choosing them
///   again changes what they may do.
/// - The friends come from `friendsProvider`: a spinner while they load, the red banner
///   with *Try again* when they cannot be loaded, *No friends yet* without friends.
/// - *Give control* calls `POST devices/{id}/delegate/` and closes the sheet; when the
///   backend says no, its sentence is in a red banner at the top and nothing is lost.
class DelegateSheet extends ConsumerStatefulWidget {
  const DelegateSheet({super.key, required this.device});

  final Device device;

  @override
  ConsumerState<DelegateSheet> createState() => _DelegateSheetState();
}

class _DelegateSheetState extends ConsumerState<DelegateSheet> {
  /// The three choices, in the order of the control.
  static const _scopes = [
    DeviceScope.playback,
    DeviceScope.songs,
    DeviceScope.full,
  ];

  DeviceScope _scope = DeviceScope.playback;
  String? _friendId;
  bool _busy = false;
  String? _problem;

  Future<void> _give(List<Person> friends) async {
    final friend = friends.where((p) => p.id == _friendId).firstOrNull;
    if (friend == null || _busy) return;
    setState(() {
      _busy = true;
      _problem = null;
    });
    try {
      await ref
          .read(devicesProvider.notifier)
          .delegate(widget.device, friend, _scope);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _problem = ApiException.from(error).message;
      });
      return;
    }
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final friends = ref.watch(friendsProvider);
    final all = friends.value?.friends ?? const <Person>[];
    final given = {
      for (final d in widget.device.delegations) d.friend.id: d.scope,
    };
    return AppBottomSheet(
      title: 'Delegate Control',
      minHeight: 744,
      contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      footer: PrimaryButton(
        label: 'Give control',
        isLoading: _busy,
        onPressed: _friendId == null ? null : () => _give(all),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_problem case final problem?) ...[
            AppBanner(kind: AppBannerKind.error, message: problem),
            const SizedBox(height: 16),
          ],
          Text(
            'Choose a friend and what they may do on ${widget.device.name}.',
            style: AppText.body14.copyWith(color: AppColors.textSoft),
          ),
          const SizedBox(height: 24),
          Text('WHAT THEY MAY DO', style: _label),
          const SizedBox(height: 8),
          AppSegmentedControl(
            labels: const ['Play & pause', 'Songs', 'Full'],
            selectedIndex: _scopes.indexOf(_scope),
            onSelected: _busy
                ? null
                : (index) => setState(() => _scope = _scopes[index]),
          ),
          const SizedBox(height: 8),
          Text(
            _scope.words,
            style: AppText.body12.copyWith(color: AppColors.textSoft),
          ),
          const SizedBox(height: 24),
          Text('FRIEND', style: _label),
          const SizedBox(height: 8),
          if (friends.hasValue && all.isEmpty)
            const EmptyNote('No friends yet. Add friends first.')
          else if (friends.hasValue)
            for (final person in all) ...[
              InviteFriendRow(
                name: given[person.id] == null
                    ? person.name
                    : '${person.name} · ${given[person.id]!.words}',
                image: person.avatarUrl == null
                    ? null
                    : NetworkImage(person.avatarUrl!),
                premium: person.premium,
                selected: person.id == _friendId,
                onTap: _busy
                    ? null
                    : () => setState(
                        () => _friendId = _friendId == person.id
                            ? null
                            : person.id,
                      ),
              ),
              const SizedBox(height: 8),
            ]
          else if (friends.hasError)
            AppBanner(
              kind: AppBannerKind.error,
              message: ApiException.from(friends.error!).message,
              linkLabel: 'Try again',
              onLinkPressed: () => ref.read(friendsProvider.notifier).reload(),
            )
          else
            const ListSpinner('Loading your friends'),
        ],
      ),
    );
  }

  /// The small labels of the sheet (Figma: Label/12/Medium, soft).
  TextStyle get _label => AppText.label.copyWith(color: AppColors.textSoft);
}
