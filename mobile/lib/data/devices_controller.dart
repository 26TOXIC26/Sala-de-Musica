import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'device.dart';
import 'devices_repository.dart';
import 'person.dart';
import 'this_device.dart';

/// The devices of the user who is logged in, with the friends who control them (the
/// devices page, plan.md 5.11).
///
/// Like the friends, the state is an `AsyncValue` (*loading*, *data*, *error*), it
/// loads the first time that somebody asks and stays in memory. It registers this
/// device first ([thisDeviceProvider]), so this device is always in the list, and it
/// loads again when the user or the server address changes. A change (give, revoke,
/// remove) is in the list as soon as the backend says yes.
class DevicesController extends AsyncNotifier<List<Device>> {
  /// How many times [build] ran: an answer that comes after a new build (another
  /// user) is not put in the list (see `MyProfileController._builds`).
  int _builds = 0;

  @override
  Future<List<Device>> build() async {
    _builds++;
    await waitForProvider(ref.watch(thisDeviceProvider.future));
    return ref.watch(devicesRepositoryProvider).fetchMine();
  }

  /// Loads the list again (*Rescan* and *Try again*). A registration that failed
  /// is tried again too.
  Future<void> reload() async {
    if (ref.read(thisDeviceProvider).hasError) {
      ref.invalidate(thisDeviceProvider);
    }
    ref.invalidateSelf();
    try {
      await future;
    } catch (_) {
      // The page shows the problem.
    }
  }

  /// Gives the control of [device] to [friend], or changes their [scope]. Throws an
  /// `ApiException` when the backend refuses.
  Future<void> delegate(Device device, Person friend, DeviceScope scope) async {
    final build = _builds;
    final delegation = await ref
        .read(devicesRepositoryProvider)
        .delegate(device.id, friendId: friend.id, scope: scope);
    _change(build, device.id, (current) {
      final others = current.delegations;
      final index = others.indexWhere((d) => d.friend.id == friend.id);
      return current.withDelegations(
        index < 0
            ? [...others, delegation]
            : [
                for (var i = 0; i < others.length; i++)
                  i == index ? delegation : others[i],
              ],
      );
    });
  }

  /// Takes the control of [device] back from [friend]. Throws an `ApiException`
  /// when the backend refuses.
  Future<void> revoke(Device device, Person friend) async {
    final build = _builds;
    await ref
        .read(devicesRepositoryProvider)
        .revoke(device.id, friendId: friend.id);
    _change(
      build,
      device.id,
      (current) => current.withDelegations([
        for (final d in current.delegations)
          if (d.friend.id != friend.id) d,
      ]),
    );
  }

  /// Removes [device] and its friends. Throws an `ApiException` when the backend
  /// refuses.
  Future<void> remove(Device device) async {
    final build = _builds;
    await ref.read(devicesRepositoryProvider).remove(device.id);
    if (!ref.mounted || build != _builds) return;
    final list = state.value;
    if (list == null) return;
    state = AsyncData([
      for (final d in list)
        if (d.id != device.id) d,
    ]);
  }

  void _change(int build, String deviceId, Device Function(Device) change) {
    // The user may have logged out while we waited (rule 16 of plan 4.4).
    if (!ref.mounted || build != _builds) return;
    final list = state.value;
    if (list == null) return;
    state = AsyncData([for (final d in list) d.id == deviceId ? change(d) : d]);
  }
}

/// The devices of the user who is logged in. `retry: null` as for the friends: the user
/// sees the problem at once.
final devicesProvider = AsyncNotifierProvider<DevicesController, List<Device>>(
  DevicesController.new,
  retry: (retryCount, error) => null,
);
