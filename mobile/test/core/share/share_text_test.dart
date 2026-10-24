import 'package:app/core/share/share_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:share_plus_platform_interface/share_plus_platform_interface.dart';

void main() {
  group('songShareText', () {
    test('says the song and the artist, and the name of the app', () {
      expect(
        songShareText(title: 'Get Lucky', artist: 'Daft Punk'),
        'Listening to “Get Lucky” by Daft Punk on Music Room.',
      );
    });

    test('a title with quotes or an & is written as it is', () {
      expect(
        songShareText(title: 'Sunset "Flight"', artist: 'Arlo Parks & Ezra'),
        'Listening to “Sunset "Flight"” by Arlo Parks & Ezra on Music Room.',
      );
    });

    test('no address of the preview is in it (it ends in about 3 hours)', () {
      final text = songShareText(title: 'A', artist: 'B');
      expect(text, isNot(contains('http')));
    });
  });

  test('the app has a way to share, and a test can replace it', () async {
    final shared = <String>[];
    final container = ProviderContainer(
      overrides: [
        shareTextProvider.overrideWithValue((text) async => shared.add(text)),
      ],
    );
    addTearDown(container.dispose);

    await container.read(shareTextProvider)('hello');

    expect(shared, ['hello']);
    // Without the override the provider gives a real function (a test never calls it).
    final real = ProviderContainer();
    addTearDown(real.dispose);
    expect(real.read(shareTextProvider), isA<ShareText>());
  });

  test(
    'the real function gives the text to the share sheet of the platform',
    () async {
      // A fake platform: no share sheet is opened. (This must be set before the first
      // use of `SharePlus.instance`, which is why it is the only test that shares.)
      final platform = _FakeSharePlatform();
      SharePlatform.instance = platform;
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await container.read(shareTextProvider)(
        'Listening to “A” by B on Music Room.',
      );

      expect(platform.shared, hasLength(1));
      expect(
        platform.shared.single.text,
        'Listening to “A” by B on Music Room.',
      );
      expect(platform.shared.single.uri, isNull);
      // Only the text: no title or subject (an e-mail would get a subject).
      expect(platform.shared.single.subject, isNull);
      expect(platform.shared.single.title, isNull);
      expect(platform.shared.single.files, isNull);
    },
  );

  test('a platform that cannot share makes the function throw', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    // (The platform of the test before is still there: an empty text is refused by
    // share_plus itself, before the platform.)
    expect(container.read(shareTextProvider)(''), throwsArgumentError);
  });
}

/// A share sheet that only remembers what it was asked.
class _FakeSharePlatform extends SharePlatform {
  final List<ShareParams> shared = [];

  @override
  Future<ShareResult> share(ShareParams params) async {
    shared.add(params);
    return ShareResult.unavailable;
  }
}
