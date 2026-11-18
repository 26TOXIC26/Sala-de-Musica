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
///
/// Since 7.5, under them, **Shared with me** (not drawn in Figma: the same heading and
/// cards): the devices that friends gave to the user ([sharedDevicesProvider]), each
/// with its owner and what it plays, kept live by its socket while the page shows it,
/// and the buttons of the scope that the user got (*Play* or *Pause*, *Choose a song*
/// with the track search). The buttons are pale while the device is not connected or
/// while a command is on its way; *Rescan* loads both lists.
///
/// On a wide window (bonus VI.1) the content is a column in the middle, at most
/// [_maxWidth] wide, and each list puts its cards in columns; the arrow and the
/// picture of the top bar stand at the edges of that column. On a phone held
/// sideways the content keeps clear of the notch on the left and on the right.
class DevicesPage extends ConsumerStatefulWidget {
  const DevicesPage({super.key});

  @override
  ConsumerState<DevicesPage> createState() => _DevicesPageState();
}

/// The widest content of the page on a wide window: a page of cards in columns.
const double _maxWidth = AppLayout.wideMaxWidth;

/// The narrowest card of a column, and the most columns.
const double _minCardWidth = 340;
const int _maxColumns = 3;

/// A note of an empty list is as wide as two cards at most, at the left like the
/// cards: a column of one card would break its sentence in two.
const int _noteColumns = 2;

class _DevicesPageState extends ConsumerState<DevicesPage> {
  /// The changes on their way: `revoke <device> <friend>`, `remove <device>` and
  /// `command <device>`. Their buttons are pale until the backend answers.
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

  /// Loads both lists again.
  void _rescan() {
    unawaited(ref.read(devicesProvider.notifier).reload());
    unawaited(ref.read(sharedDevicesProvider.notifier).reload());
  }

  Future<void> _command(SharedDevice device, String action) => _change(
    'command ${device.id}',
    () => ref.read(sharedDevicesProvider.notifier).command(device, action),
  );

  /// The track search: *Add* plays the song on the device of the friend.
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
    // When the player socket of this device opens (the page may be read just before),
    // the list is read again: this device says *Online* at once.
    ref.listen(deviceLinkProvider, (previous, next) {
      if (next == RoomLinkStatus.live && previous != RoomLinkStatus.live) {
        unawaited(ref.read(devicesProvider.notifier).reload());
      }
    });
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          // The room between the notches of a phone held sideways.
          final width = constraints.maxWidth - insets.left - insets.right;
          final wide = !WindowSize.forWidth(width).isCompact;
          // On a phone the parts have their own 20 at the sides (Figma); on a wide
          // page the list puts its content column in the middle instead.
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

  /// The cards of a list: 16 apart one under the other on a phone, in columns on a
  /// wide page ([grid]), at most [maxColumns].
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

  /// The cards, or the look of the loading, of the problem, of no device.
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

  /// The devices of the friends, or the look of the loading, of the problem, of none.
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
    // Its socket stays open while the page shows it: the card is live.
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
