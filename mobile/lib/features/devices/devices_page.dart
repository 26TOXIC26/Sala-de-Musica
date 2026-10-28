import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../core/api/api_exception.dart';
import '../../core/clock/clock.dart';
import '../../data/device.dart';
import '../../data/devices_controller.dart';
import '../../data/this_device.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/back_top_bar.dart';
import '../../shared/widgets/list_states.dart';
import '../profile/my_avatar.dart';
import 'delegate_row.dart';
import 'delegate_sheet.dart';
import 'device_card.dart';
import 'device_text.dart';
import 'devices_intro.dart';

/// The devices page (`/profile/devices`): the copies of the app where the user is
/// logged in, and the friends who control their music (the third service of the
/// subject, *Music Control Delegation*; plan.md 5.11).
///
/// Figma: *Delegated Music Control & Devices* (`1:2360`), 390 wide. The page scrolls
/// under the frosted [BackTopBar] (*Delegated Audio Devices*): the introduction, then 8
/// and the devices (20 at the sides, 16 between the heading and each card), the note
/// about safety, and 40 under it.
///
/// Since 7.4 the devices are the real ones ([devicesProvider], which registers this
/// device first): a spinner while they load (no number in the heading), the red banner
/// with *Try again* when they cannot be loaded, and a short note when there is none.
/// *Rescan* loads them again (the list stays while it loads). On each card: the friends
/// who control it with *Revoke*, *Delegate Control* (the sheet with a friend and what
/// they may do), *This device* on the device that the user holds, and the round
/// button that removes a device in standby (not this device: it would register
/// itself again). A change that the backend refuses shows its sentence above the
/// devices.
class DevicesPage extends ConsumerStatefulWidget {
  const DevicesPage({super.key});

  @override
  ConsumerState<DevicesPage> createState() => _DevicesPageState();
}

class _DevicesPageState extends ConsumerState<DevicesPage> {
  /// The changes on their way: `revoke <device> <friend>` and `remove <device>`. Their
  /// buttons are pale until the backend answers.
  final Set<String> _busy = {};

  /// The sentence of the backend after a change that it refused.
  String? _problem;

  /// The arrow goes to the Profile tab: the page is opened with `go` (from the link of
  /// the Private Vault card, or at its address).
  void _back() => context.go(AppRoutes.profile);

  Future<void> _change(String key, Future<void> Function() change) async {
    setState(() {
      _busy.add(key);
      _problem = null;
    });
    try {
      await change();
    } catch (error) {
      if (mounted) setState(() => _problem = ApiException.from(error).message);
    } finally {
      if (mounted) setState(() => _busy.remove(key));
    }
  }

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.paddingOf(context);
    final devices = ref.watch(devicesProvider);
    final notifier = ref.read(devicesProvider.notifier);
    final list = devices.value;
    return Scaffold(
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: EdgeInsets.only(
              top: insets.top + 64,
              bottom: insets.bottom + 40,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const DevicesIntro(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: Column(
                    children: [
                      DevicesHeading(
                        count: list?.length,
                        onRescan: devices.isLoading ? null : notifier.reload,
                      ),
                      if (_problem case final problem?) ...[
                        const SizedBox(height: 16),
                        AppBanner(kind: AppBannerKind.error, message: problem),
                      ],
                      const SizedBox(height: 16),
                      ..._devices(devices, notifier),
                    ],
                  ),
                ),
                const DevicesSafetyNote(),
              ],
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: BackTopBar(
              title: 'Delegated Audio Devices',
              onBack: _back,
              trailing: const MyAvatar(),
            ),
          ),
        ],
      ),
    );
  }

  /// The cards (16 apart), or the look of the loading, of the problem, of no device.
  List<Widget> _devices(
    AsyncValue<List<Device>> devices,
    DevicesController notifier,
  ) {
    final list = devices.value;
    if (list == null) {
      if (devices.hasError) {
        return [
          AppBanner(
            kind: AppBannerKind.error,
            message: ApiException.from(devices.error!).message,
            linkLabel: 'Try again',
            onLinkPressed: notifier.reload,
          ),
        ];
      }
      return const [ListSpinner('Loading your devices')];
    }
    if (list.isEmpty) {
      return const [
        EmptyNote('No device yet. Open the app on a phone or a browser.'),
      ];
    }
    final myClientId = ref.watch(deviceClientIdProvider);
    final now = ref.watch(clockProvider)();
    return [
      for (final (index, device) in list.indexed) ...[
        if (index > 0) const SizedBox(height: 16),
        _card(device, notifier, myClientId: myClientId, now: now),
      ],
    ];
  }

  Widget _card(
    Device device,
    DevicesController notifier, {
    required String myClientId,
    required DateTime now,
  }) {
    final look = deviceLook(device);
    final isThisDevice = device.clientId == myClientId;
    final removing = 'remove ${device.id}';
    return DeviceCard(
      key: ValueKey(device.id),
      look: look,
      name: device.name,
      line: deviceLine(device, now),
      delegates: [
        for (final delegation in device.delegations)
          DelegateRow(
            name: delegation.friend.name,
            scopeText: delegation.scope.words,
            picture: delegation.friend.avatarUrl == null
                ? null
                : NetworkImage(delegation.friend.avatarUrl!),
            onRevoke:
                _busy.contains('revoke ${device.id} ${delegation.friend.id}')
                ? null
                : () => _change(
                    'revoke ${device.id} ${delegation.friend.id}',
                    () => notifier.revoke(device, delegation.friend),
                  ),
          ),
      ],
      footnote: isThisDevice ? 'This device' : null,
      onDelegate: () => showDelegateSheet(context, device),
      onRemove: look != DeviceCardLook.standby || isThisDevice
          ? null
          : () => _change(removing, () => notifier.remove(device)),
      removing: _busy.contains(removing),
    );
  }
}
