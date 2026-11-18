import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'device.dart';
import 'devices_repository.dart';
import 'person.dart';
import 'this_device.dart';

class DevicesController extends AsyncNotifier<List<Device>> {
  int _builds = 0;

  @override
  Future<List<Device>> build() async {
    _builds++;
    await waitForProvider(ref.watch(thisDeviceProvider.future));
    return ref.watch(devicesRepositoryProvider).fetchMine();
  }

  Future<void> reload() async {
    if (ref.read(thisDeviceProvider).hasError) {
      ref.invalidate(thisDeviceProvider);
    }
    ref.invalidateSelf();
    try {
      await future;
    } catch (_) {}
  }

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
    if (!ref.mounted || build != _builds) return;
    final list = state.value;
    if (list == null) return;
    state = AsyncData([for (final d in list) d.id == deviceId ? change(d) : d]);
  }
}

final devicesProvider = AsyncNotifierProvider<DevicesController, List<Device>>(
  DevicesController.new,
  retry: (retryCount, error) => null,
);
