import 'package:app/data/device.dart';
import 'package:app/data/person.dart';
import 'package:app/data/track.dart';
import 'package:app/features/devices/device_card.dart';
import 'package:app/features/devices/device_text.dart';
import 'package:flutter_test/flutter_test.dart';

// The words and the look of a device card, from the data of a device (mini phase 7.4).

final _now = DateTime.utc(2026, 10, 28, 12);
const _song = Track(id: '1', title: 'Midnight City', artist: 'M83');
const _bob = DeviceDelegation(
  friend: Person(id: 'u-bob', name: 'Bob'),
  scope: DeviceScope.full,
);

Device _device({
  bool online = false,
  DateTime? lastSeen,
  NowPlaying? nowPlaying,
  List<DeviceDelegation> delegations = const [],
}) => Device(
  id: 'd-1',
  clientId: 'abc',
  name: 'Pixel 8',
  isOnline: online,
  lastSeen: lastSeen,
  nowPlaying: nowPlaying,
  delegations: delegations,
);

void main() {
  test('the look: standby when it is not connected, shared with a friend, '
      'host without one', () {
    expect(deviceLook(_device()), DeviceCardLook.standby);
    expect(
      deviceLook(_device(delegations: const [_bob])),
      DeviceCardLook.standby,
    );
    expect(deviceLook(_device(online: true)), DeviceCardLook.host);
    expect(
      deviceLook(_device(online: true, delegations: const [_bob])),
      DeviceCardLook.shared,
    );
  });

  test('the line of a shared device says what it plays', () {
    Device shared(NowPlaying? now) =>
        _device(online: true, delegations: const [_bob], nowPlaying: now);
    expect(
      deviceLine(shared(const NowPlaying(track: _song, playing: true)), _now),
      'Connected · Playing Midnight City',
    );
    expect(
      deviceLine(shared(const NowPlaying(track: _song, playing: false)), _now),
      'Connected · Paused · Midnight City',
    );
    expect(
      deviceLine(shared(const NowPlaying(track: null, playing: false)), _now),
      'Connected · Nothing playing',
    );
    expect(deviceLine(shared(null), _now), 'Connected · Nothing playing');
  });

  test('a device of its owner only says so', () {
    expect(
      deviceLine(
        _device(
          online: true,
          nowPlaying: const NowPlaying(track: _song, playing: true),
        ),
        _now,
      ),
      'Controlled by You (Host)',
    );
  });

  test('a device in standby says when it was heard', () {
    expect(deviceLine(_device(), _now), 'Not connected yet');
    expect(
      deviceLine(
        _device(lastSeen: _now.subtract(const Duration(seconds: 20))),
        _now,
      ),
      'Last seen just now',
    );
    expect(
      deviceLine(
        _device(lastSeen: _now.subtract(const Duration(minutes: 5))),
        _now,
      ),
      'Last seen 5m ago',
    );
    expect(
      deviceLine(
        _device(
          lastSeen: _now.subtract(const Duration(days: 3)),
          delegations: const [_bob],
        ),
        _now,
      ),
      'Last seen 3d ago',
    );
  });

  test('what plays, alone', () {
    expect(nowPlayingText(null), 'Nothing playing');
    expect(
      nowPlayingText(const NowPlaying(track: _song, playing: true)),
      'Playing Midnight City',
    );
    expect(
      nowPlayingText(const NowPlaying(track: _song, playing: false)),
      'Paused · Midnight City',
    );
  });

  test('when, alone', () {
    expect(lastSeenText(null, _now), 'Not connected yet');
    expect(
      lastSeenText(_now.subtract(const Duration(hours: 2)), _now),
      'Last seen 2h ago',
    );
  });
}
