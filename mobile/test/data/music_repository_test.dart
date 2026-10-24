import 'dart:convert';

import 'package:app/core/api/api_client.dart';
import 'package:app/core/api/api_exception.dart';
import 'package:app/data/music_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_auth_backend.dart';
import '../helpers/fake_http_adapter.dart';
import '../helpers/pump_app.dart';

MusicRepository _repositoryWith(FakeHttpAdapter adapter) {
  final dio = createDio(
    serverAddress: 'http://localhost:8000',
    clientInfo: fakeClientInfo,
    adapter: adapter,
  );
  return MusicRepository(dio);
}

FakeHttpAdapter _answering(List<Map<String, Object?>> rows) {
  return FakeHttpAdapter((options) async => jsonAnswer(jsonEncode(rows), 200));
}

void main() {
  test('asks GET music/search/?q=...&limit=20 and gives the songs', () async {
    final adapter = _answering([
      trackRow(id: '1', title: 'Get Lucky', seconds: 369),
    ]);

    final songs = await _repositoryWith(adapter).search('daft punk');

    final request = adapter.requests.single;
    expect(request.method, 'GET');
    expect(request.uri.path, '/api/music/search/');
    expect(request.uri.queryParameters, {'q': 'daft punk', 'limit': '20'});
    expect(songs.map((song) => song.title), ['Get Lucky']);
    expect(songs.single.durationSec, 369);
  });

  test('the text is cut at both ends', () async {
    final adapter = _answering([]);

    await _repositoryWith(adapter).search('  m83  ');

    expect(adapter.requests.single.uri.queryParameters['q'], 'm83');
  });

  test('a text with an &, a space or a letter with an accent is sent as the '
      'address needs', () async {
    final adapter = _answering([]);

    await _repositoryWith(adapter).search('Beyoncé & Jay-Z');

    expect(adapter.requests.single.uri.queryParameters['q'], 'Beyoncé & Jay-Z');
  });

  test('another limit goes in the address', () async {
    final adapter = _answering([]);

    await _repositoryWith(adapter).search('x', limit: 5);

    expect(adapter.requests.single.uri.queryParameters['limit'], '5');
  });

  test(
    'an empty text (or only spaces) makes no call and gives no song',
    () async {
      final adapter = _answering([trackRow(id: '1', title: 'x')]);

      expect(await _repositoryWith(adapter).search(''), isEmpty);
      expect(await _repositoryWith(adapter).search('   '), isEmpty);
      expect(adapter.requests, isEmpty);
    },
  );

  test('no song found is an empty list', () async {
    expect(await _repositoryWith(_answering([])).search('zzz'), isEmpty);
  });

  test(
    'a row that is not a song is left out, the others keep their order',
    () async {
      final adapter = FakeHttpAdapter.answers(
        200,
        '[{"track_id": "1", "title": "A"}, {"title": "no id"}, 5, null, '
        '{"track_id": "2", "title": "B"}]',
      );

      final songs = await _repositoryWith(adapter).search('x');

      expect(songs.map((song) => song.id), ['1', '2']);
    },
  );

  test('a login that is dead (401) says so', () async {
    final adapter = FakeHttpAdapter.answers(
      401,
      '{"detail": "Given token not valid for any token type"}',
    );

    await expectLater(
      _repositoryWith(adapter).search('x'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.kind,
          'kind',
          ApiErrorKind.unauthorized,
        ),
      ),
    );
  });

  test('a crash of the backend (500) is a server problem', () async {
    final adapter = FakeHttpAdapter.answers(
      500,
      '<html>Server Error</html>',
      'text/html',
    );

    await expectLater(
      _repositoryWith(adapter).search('x'),
      throwsA(
        isA<ApiException>().having((e) => e.kind, 'kind', ApiErrorKind.server),
      ),
    );
  });

  test('no server: the exception says so', () async {
    await expectLater(
      _repositoryWith(FakeHttpAdapter.down()).search('x'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.kind,
          'kind',
          ApiErrorKind.noNetwork,
        ),
      ),
    );
  });

  test('an answer that is not a list is an unknown problem', () async {
    for (final body in ['{}', '{"results": []}', '"hello"', '5']) {
      await expectLater(
        _repositoryWith(FakeHttpAdapter.answers(200, body)).search('x'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.unknown,
          ),
        ),
        reason: body,
      );
    }
  });
}
