import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_layout.dart';
import '../../core/api/api_exception.dart';
import '../../core/clock/clock.dart';
import '../../core/realtime/socket_link.dart';
import '../../data/device.dart';
import '../../data/device_link.dart';
import '../../data/devices_controller.dart';
import '../../data/shared_devices.dart';
import '../../data/this_device.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/back_top_bar.dart';
import '../../shared/widgets/list_states.dart';
import '../profile/my_avatar.dart';
import '../search/track_search_host.dart';
import '../search/track_search_sheet.dart';
import 'delegate_row.dart';
import 'delegate_sheet.dart';
import 'device_columns.dart';
import 'device_card.dart';
import 'device_text.dart';
import 'devices_intro.dart';
import 'shared_controls.dart';

class DevicesPage extends ConsumerStatefulWidget {
  const DevicesPage({super.key});

  @override
  ConsumerState<DevicesPage> createState() => _DevicesPageState();
}

const double _maxWidth = AppLayout.wideMaxWidth;

const double _minCardWidth = 340;
const int _maxColumns = 3;

const int _noteColumns = 2;

class _DevicesPageState extends ConsumerState<DevicesPage> {
  final Set<String> _busy = {};

  String? _problem;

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

  void _rescan() {
    unawaited(ref.read(devicesProvider.notifier).reload());
    unawaited(ref.read(sharedDevicesProvider.notifier).reload());
  }

  Future<void> _command(SharedDevice device, String action) => _change(
    'command ${device.id}',
    () => ref.read(sharedDevicesProvider.notifier).command(device, action),
  );

  Future<void> _chooseSong(SharedDevice device) {
    return showTrackSearchSheet(
      context,
      targetName: device.name,
      onAdd: (track) async {
        await ref
            .read(sharedDevicesProvider.notifier)
            .command(device, 'play_track', track: track);
        return AddOutcome.added;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.paddingOf(context);
    final devices = ref.watch(devicesProvider);
    final notifier = ref.read(devicesProvider.notifier);
    final list = devices.value;
    final shared = ref.watch(sharedDevicesProvider);
    ref.listen(deviceLinkProvider, (previous, next) {
      if (next == RoomLinkStatus.live && previous != RoomLinkStatus.live) {
        unawaited(ref.read(devicesProvider.notifier).reload());
      }
    });
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth - insets.left - insets.right;
          final wide = !WindowSize.forWidth(width).isCompact;
          final side = wide
              ? AppLayout.sideInset(width, maxWidth: _maxWidth)
              : 0.0;
          final edge = wide ? 0.0 : 20.0;
          return Stack(
            children: [
              SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  insets.left + side,
                  insets.top + 64,
                  insets.right + side,
                  insets.bottom + 40,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DevicesIntro(
                      padding: DevicesIntro.phonePadding.copyWith(
                        left: edge,
                        right: edge,
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(edge, 8, edge, 0),
                      child: Column(
                        children: [
                          DevicesHeading(
                            count: list?.length,
                            onRescan: devices.isLoading ? null : _rescan,
                          ),
                          if (_problem case final problem?) ...[
                            const SizedBox(height: 16),
                            AppBanner(
                              kind: AppBannerKind.error,
                              message: problem,
                            ),
                          ],
                          const SizedBox(height: 16),
                          ..._devices(devices, notifier, grid: wide),
                          const SizedBox(height: 24),
                          DevicesHeading(
                            title: 'Shared with me',
                            count: shared.value?.length,
                            onRescan: null,
                            rescan: false,
                          ),
                          const SizedBox(height: 16),
                          ..._shared(shared, grid: wide),
                        ],
                      ),
                    ),
                    DevicesSafetyNote(
                      padding: DevicesSafetyNote.phonePadding.copyWith(
                        left: edge,
                        right: edge,
                      ),
                    ),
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
                  contentMaxWidth: wide ? _maxWidth : null,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _cards(
    List<Widget> cards, {
    required bool grid,
    int maxColumns = _maxColumns,
  }) {
    if (grid) {
      return [
        DeviceColumns(
          minCardWidth: _minCardWidth,
          maxColumns: maxColumns,
          children: cards,
        ),
      ];
    }
    return [
      for (final (index, card) in cards.indexed) ...[
        if (index > 0) const SizedBox(height: 16),
        card,
      ],
    ];
  }

  List<Widget> _devices(
    AsyncValue<List<Device>> devices,
    DevicesController notifier, {
    required bool grid,
  }) {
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
      return _cards(
        const [
          EmptyNote('No device yet. Open the app on a phone or a browser.'),
        ],
        grid: grid,
        maxColumns: _noteColumns,
      );
    }
    final myClientId = ref.watch(deviceClientIdProvider);
    final now = ref.watch(clockProvider)();
    return _cards([
      for (final device in list)
        _card(device, notifier, myClientId: myClientId, now: now),
    ], grid: grid);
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
            picture: avatarImage(delegation.friend.avatarUrl),
            premium: delegation.friend.premium,
            friendId: delegation.friend.id,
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

  List<Widget> _shared(
    AsyncValue<List<SharedDevice>> shared, {
    required bool grid,
  }) {
    final list = shared.value;
    if (list == null) {
      if (shared.hasError) {
        return [
          AppBanner(
            kind: AppBannerKind.error,
            message: ApiException.from(shared.error!).message,
            linkLabel: 'Try again',
            onLinkPressed: ref.read(sharedDevicesProvider.notifier).reload,
          ),
        ];
      }
      return const [ListSpinner('Loading the devices of your friends')];
    }
    if (list.isEmpty) {
      return _cards(
        const [
          EmptyNote(
            'When a friend gives you the control of a device, it is here.',
          ),
        ],
        grid: grid,
        maxColumns: _noteColumns,
      );
    }
    final now = ref.watch(clockProvider)();
    return _cards([
      for (final device in list) _sharedCard(device, now),
    ], grid: grid);
  }

  Widget _sharedCard(SharedDevice device, DateTime now) {
    ref.watch(sharedDeviceLinkProvider(device.id));
    final usable = device.isOnline && !_busy.contains('command ${device.id}');
    final state = device.isOnline
        ? nowPlayingText(device.nowPlaying)
        : lastSeenText(device.lastSeen, now);
    return DeviceCard(
      look: device.isOnline ? DeviceCardLook.shared : DeviceCardLook.standby,
      name: device.name,
      owner: device.owner,
      line: state,
      controls: SharedControls(
        scope: device.scope,
        playing: device.nowPlaying?.playing ?? false,
        onPlay: usable ? () => _command(device, 'play') : null,
        onPause: usable ? () => _command(device, 'pause') : null,
        onChooseSong: usable ? () => _chooseSong(device) : null,
      ),
    );
  }
}
