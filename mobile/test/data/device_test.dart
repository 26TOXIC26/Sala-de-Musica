import 'package:app/data/device.dart';
import 'package:app/data/person.dart';
import 'package:app/data/track.dart';
import 'package:flutter_test/flutter_test.dart';

// The devices of the user as the backend answers them (mini phase 7.4; the shapes are
// the ones of backend/apps/devices/serializers.py).

const _track = {
  'track_id': '3135556',
  'title': 'Harder, Better, Faster, Stronger',
  'artist': 'Daft Punk',
  'album_art_url': 'https://cdn-images.dzcdn.net/images/cover/1/500x500.jpg',
  'preview_audio_url': 'https://cdnt-preview.dzcdn.net/api/1/1/song.mp3',
  'duration_sec': 224,
};

Map<String, Object?> _device({
  Object? id = 'd-1',
  Object? name = 'Pixel 8',
  Object? delegations = const [],
  Object? nowPlaying,
  Object? lastSeen = '2026-10-28T10:00:00.123456Z',
  Object? online = true,
}) => {
  'id': id,
  'client_id': 'abcdef0123456789',
  'name': name,
  'platform': 'Android',
  'app_version': '1.0.0',
  'is_online': online,
  'last_seen': lastSeen,
  'now_playing': nowPlaying,
  'delegations': delegations,
  'created_at': '2026-10-28T09:00:00Z',
  'updated_at': '2026-10-28T09:00:00Z',
};

Map<String, Object?> _delegation(String id, String name, Object? scope) => {
  'user': {'id': id, 'display_name': name, 'avatar_url': null},
  'scope': scope,
  'created_at': '2026-10-28T09:00:00Z',
  'updated_at': '2026-10-28T09:00:00Z',
};

void main() {
  group('DeviceScope', () {
    test('reads the three names of the API, and nothing else', () {
      expect(DeviceScope.fromAnswer('PLAYBACK'), DeviceScope.playback);
      expect(DeviceScope.fromAnswer('SONGS'), DeviceScope.songs);
      expect(DeviceScope.fromAnswer('FULL'), DeviceScope.full);
      for (final wrong in ['full', 'SKIP', '', null, 3]) {
        expect(DeviceScope.fromAnswer(wrong), isNull, reason: '$wrong');
      }
    });

    test('says what it allows, in the words of the app', () {
      expect(DeviceScope.playback.allowsPlayback, isTrue);
      expect(DeviceScope.playback.allowsSongs, isFalse);
      expect(DeviceScope.songs.allowsPlayback, isFalse);
      expect(DeviceScope.songs.allowsSongs, isTrue);
      expect(DeviceScope.full.allowsPlayback, isTrue);
      expect(DeviceScope.full.allowsSongs, isTrue);
      expect(DeviceScope.playback.words, 'Play and pause only');
      expect(DeviceScope.songs.words, 'Song choice only');
      expect(DeviceScope.full.words, 'Full playback + song choice');
      expect(DeviceScope.values.map((s) => s.apiName), [
        'PLAYBACK',
        'SONGS',
        'FULL',
      ]);
    });
  });

  group('NowPlaying', () {
    test('reads a song and whether it plays', () {
      final now = NowPlaying.fromAnswer({'track': _track, 'playing': true})!;
      expect(now.track, Track.fromAnswer(_track));
      expect(now.playing, isTrue);
      expect(
        NowPlaying.fromAnswer({'track': null, 'playing': false}),
        const NowPlaying(track: null, playing: false),
      );
    });

    test('is null for a wrong shape', () {
      for (final wrong in [
        null,
        'playing',
        {'track': _track},
        {'track': _track, 'playing': 'yes'},
      ]) {
        expect(NowPlaying.fromAnswer(wrong), isNull, reason: '$wrong');
      }
    });

    test('two equal states are equal', () {
      final a = NowPlaying.fromAnswer({'track': _track, 'playing': true});
      final b = NowPlaying.fromAnswer({'track': _track, 'playing': true});
      final c = NowPlaying.fromAnswer({'track': _track, 'playing': false});
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(c));
    });
  });

  group('Device', () {
    test('reads a device with its friends', () {
      final device = Device.fromAnswer(
        _device(
          delegations: [
            _delegation('u-bob', 'Bob Dylan', 'FULL'),
            _delegation('u-dina', 'Dina', 'PLAYBACK'),
          ],
          nowPlaying: {'track': _track, 'playing': false},
        ),
      )!;

      expect(device.id, 'd-1');
      expect(device.clientId, 'abcdef0123456789');
      expect(device.name, 'Pixel 8');
      expect(device.platform, 'Android');
      expect(device.appVersion, '1.0.0');
      expect(device.isOnline, isTrue);
      expect(device.lastSeen, DateTime.utc(2026, 10, 28, 10, 0, 0, 123, 456));
      expect(device.lastSeen!.isUtc, isTrue);
      expect(device.nowPlaying!.playing, isFalse);
      expect(device.delegations, const [
        DeviceDelegation(
          friend: Person(id: 'u-bob', name: 'Bob Dylan'),
          scope: DeviceScope.full,
        ),
        DeviceDelegation(
          friend: Person(id: 'u-dina', name: 'Dina'),
          scope: DeviceScope.playback,
        ),
      ]);
      expect(device.toString(), 'Device(Pixel 8)');
    });

    test('a device that never connected, and wrong values', () {
      final device = Device.fromAnswer(
        _device(
          name: '  ',
          online: 'yes',
          lastSeen: null,
          delegations: [
            _delegation('u-bob', 'Bob Dylan', 'SKIP'),
            {'scope': 'FULL'},
            'nope',
            _delegation('u-dina', '', 'SONGS'),
          ],
        ),
      )!;

      expect(device.name, 'Unnamed device');
      expect(device.isOnline, isFalse);
      expect(device.lastSeen, isNull);
      expect(device.nowPlaying, isNull);
      expect(device.delegations, const [
        DeviceDelegation(
          friend: Person(id: 'u-dina', name: 'Unknown'),
          scope: DeviceScope.songs,
        ),
      ]);
      expect(
        Device.fromAnswer(_device(delegations: 'nope'))!.delegations,
        isEmpty,
      );
      expect(Device.fromAnswer(_device(lastSeen: 'soon'))!.lastSeen, isNull);
    });

    test(
      'a device made in the app is offline, with nothing known, by default',
      () {
        const device = Device(id: 'd-1', clientId: 'abc', name: 'Pixel 8');
        expect(device.isOnline, isFalse);
        expect(device.platform, '');
        expect(device.appVersion, '');
        expect(device.lastSeen, isNull);
        expect(device.nowPlaying, isNull);
        expect(device.delegations, isEmpty);
      },
    );

    test('is null without an id', () {
      expect(Device.fromAnswer(_device(id: null)), isNull);
      expect(Device.fromAnswer(_device(id: ' ')), isNull);
      expect(Device.fromAnswer('device'), isNull);
    });

    test('withDelegations keeps everything else', () {
      final device = Device.fromAnswer(
        _device(nowPlaying: {'track': _track, 'playing': true}),
      )!;
      const friend = DeviceDelegation(
        friend: Person(id: 'u-bob', name: 'Bob'),
        scope: DeviceScope.songs,
      );
      final changed = device.withDelegations(const [friend]);
      expect(changed.delegations, const [friend]);
      expect(
        [
          changed.id,
          changed.clientId,
          changed.name,
          changed.platform,
          changed.appVersion,
          changed.isOnline,
          changed.lastSeen,
          changed.nowPlaying,
        ],
        [
          device.id,
          device.clientId,
          device.name,
          device.platform,
          device.appVersion,
          device.isOnline,
          device.lastSeen,
          device.nowPlaying,
        ],
      );
    });
  });

  group('a person of the devices API', () {
    test('reads the id, the name and the picture', () {
      expect(
        personFromAnswer({
          'id': ' u-1 ',
          'display_name': ' Ana ',
          'avatar_url': 'https://example.com/a.png',
        }),
        const Person(
          id: 'u-1',
          name: 'Ana',
          avatarUrl: 'https://example.com/a.png',
        ),
      );
      expect(
        personFromAnswer({'id': 'u-1', 'display_name': null, 'avatar_url': ''}),
        const Person(id: 'u-1', name: 'Unknown'),
      );
      expect(personFromAnswer({'display_name': 'Ana'}), isNull);
      expect(personFromAnswer(null), isNull);
    });
  });

  group('SharedDevice (7.5)', () {
    Map<String, Object?> row({
      Object? id = 'd-9',
      Object? scope = 'SONGS',
      Object? owner = const {
        'id': 'u-bob',
        'display_name': 'Bob Dylan',
        'avatar_url': null,
      },
      Object? name = 'Bob phone',
    }) => {
      'id': id,
      'name': name,
      'platform': 'iOS',
      'is_online': true,
      'last_seen': '2026-10-28T10:00:00Z',
      'now_playing': {'track': _track, 'playing': true},
      'owner': owner,
      'scope': scope,
      'created_at': '2026-10-28T09:00:00Z',
    };

    test('reads a device of a friend: its owner, its scope, what it plays', () {
      final device = SharedDevice.fromAnswer(row())!;
      expect(device.id, 'd-9');
      expect(device.name, 'Bob phone');
      expect(device.platform, 'iOS');
      expect(device.owner, const Person(id: 'u-bob', name: 'Bob Dylan'));
      expect(device.scope, DeviceScope.songs);
      expect(device.isOnline, isTrue);
      expect(device.lastSeen, DateTime.utc(2026, 10, 28, 10));
      expect(device.nowPlaying!.track, Track.fromAnswer(_track));
      expect(device.toString(), 'SharedDevice(Bob phone of Bob Dylan)');
      expect(SharedDevice.fromAnswer(row(name: ''))!.name, 'Unnamed device');
    });

    test('is null without an id, an owner or a known scope', () {
      expect(SharedDevice.fromAnswer(row(id: null)), isNull);
      expect(SharedDevice.fromAnswer(row(owner: null)), isNull);
      expect(SharedDevice.fromAnswer(row(scope: 'ALL')), isNull);
      expect(SharedDevice.fromAnswer('device'), isNull);
    });

    test(
      'a device made in the app is offline, with nothing known, by default',
      () {
        const device = SharedDevice(
          id: 'd-1',
          name: 'Phone',
          owner: Person(id: 'u-1', name: 'Ana'),
          scope: DeviceScope.full,
        );
        expect(device.isOnline, isFalse);
        expect(device.platform, '');
        expect(device.lastSeen, isNull);
        expect(device.nowPlaying, isNull);
      },
    );

    test('withState changes only the state', () {
      final device = SharedDevice.fromAnswer(row())!;
      final paused = device.withState(
        isOnline: false,
        nowPlaying: const NowPlaying(track: null, playing: false),
      );
      expect(paused.isOnline, isFalse);
      expect(paused.nowPlaying, const NowPlaying(track: null, playing: false));
      expect(
        [
          paused.id,
          paused.name,
          paused.owner,
          paused.scope,
          paused.platform,
          paused.lastSeen,
        ],
        [
          device.id,
          device.name,
          device.owner,
          device.scope,
          device.platform,
          device.lastSeen,
        ],
      );
    });
  });

  test('trackBody: a song as the devices API wants it', () {
    final track = Track.fromAnswer(_track)!;
    expect(trackBody(track), _track);
    expect(trackBody(const Track(id: '1', title: 'A', artist: 'B')), {
      'track_id': '1',
      'title': 'A',
      'artist': 'B',
      'duration_sec': 0,
    });
  });

  group('the Premium mark of a person of the devices (bonus VI.3)', () {
    test('is_premium is read, and the default is Free', () {
      expect(
        personFromAnswer({
          'id': 'u-1',
          'display_name': 'Ana',
          'is_premium': true,
        })!.premium,
        isTrue,
      );
      expect(
        personFromAnswer({'id': 'u-1', 'display_name': 'Ana'})!.premium,
        isFalse,
      );
    });
  });
}
