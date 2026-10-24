import 'dart:convert';

import 'package:app/core/api/api_client.dart';
import 'package:app/core/api/api_exception.dart';
import 'package:app/data/people_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_auth_backend.dart';
import '../helpers/fake_http_adapter.dart';
import '../helpers/pump_app.dart';

PeopleRepository _repositoryWith(FakeHttpAdapter adapter) {
  final dio = createDio(
    serverAddress: 'http://localhost:8000',
    clientInfo: fakeClientInfo,
    adapter: adapter,
  );
  return PeopleRepository(dio);
}

void main() {
  test('asks GET users/search/?q=... and gives the profiles', () async {
    final adapter = FakeHttpAdapter(
      (options) async => jsonAnswer(
        jsonEncode([
          publicProfileRow(
            id: 'u-bob',
            name: 'Bob Dylan',
            bio: 'Rock, Indie and Jazz enthusiast',
            genres: ['Rock', 'Jazz', 'Blues'],
          ),
        ]),
        200,
      ),
    );

    final found = await _repositoryWith(adapter).search('bob');

    expect(
      adapter.requests.single.uri.toString(),
      'http://localhost:8000/api/users/search/?q=bob',
    );
    expect(found.map((p) => p.person.name), ['Bob Dylan']);
    expect(found.single.publicBio, 'Rock, Indie and Jazz enthusiast');
    expect(found.single.genres, ['Rock', 'Jazz', 'Blues']);
  });

  test('the text is cut at both ends, and a space or an @ is sent as the '
      'address needs', () async {
    final adapter = FakeHttpAdapter.answers(200, '[]');

    await _repositoryWith(adapter).search('  alex k@42.fr ');

    final request = adapter.requests.single;
    expect(request.method, 'GET');
    expect(request.uri.path, '/api/users/search/');
    expect(request.uri.queryParameters, {'q': 'alex k@42.fr'});
  });

  test('nobody found is an empty list', () async {
    expect(
      await _repositoryWith(FakeHttpAdapter.answers(200, '[]')).search('zz'),
      isEmpty,
    );
  });

  test('a row that is not a profile is left out', () async {
    final adapter = FakeHttpAdapter.answers(
      200,
      '[{"id": "u-1", "display_name": "Ann"}, {"display_name": "x"}, 5, null]',
    );

    final found = await _repositoryWith(adapter).search('a');

    expect(found.map((p) => p.person.id), ['u-1']);
  });

  test('a login that is dead (401) says so', () async {
    final adapter = FakeHttpAdapter.answers(
      401,
      '{"detail": "Given token not valid for any token type"}',
    );

    await expectLater(
      _repositoryWith(adapter).search('a'),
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
      _repositoryWith(adapter).search('a'),
      throwsA(
        isA<ApiException>().having((e) => e.kind, 'kind', ApiErrorKind.server),
      ),
    );
  });

  test('no server: the exception says so', () async {
    await expectLater(
      _repositoryWith(FakeHttpAdapter.down()).search('a'),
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
        _repositoryWith(FakeHttpAdapter.answers(200, body)).search('a'),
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

  group('fetchProfile', () {
    const stranger =
        '{"id": "u-bob", "display_name": "Bob Dylan", "avatar_url": null, '
        '"public_bio": "Rock", "music_preferences": ["Rock", "Jazz"]}';

    test('GET users/{id}/ gives the profile of a stranger: no friends-only '
        'text', () async {
      final adapter = FakeHttpAdapter.answers(200, stranger);

      final profile = await _repositoryWith(adapter).fetchProfile('u-bob');

      final request = adapter.requests.single;
      expect(request.method, 'GET');
      expect(request.uri.toString(), 'http://localhost:8000/api/users/u-bob/');
      expect(profile.person.name, 'Bob Dylan');
      expect(profile.publicBio, 'Rock');
      expect(profile.genres, ['Rock', 'Jazz']);
      expect(profile.friendsOnlyBio, isNull);
    });

    test('a friend: the friends-only text comes too', () async {
      final adapter = FakeHttpAdapter.answers(
        200,
        stranger.replaceFirst(
          '"public_bio"',
          '"friends_only_bio": "Come on Sundays", "public_bio"',
        ),
      );

      final profile = await _repositoryWith(adapter).fetchProfile('u-bob');

      expect(profile.friendsOnlyBio, 'Come on Sundays');
    });

    test('an id with a character that an address cannot have is written '
        'safely', () async {
      final adapter = FakeHttpAdapter.answers(200, stranger);

      await _repositoryWith(adapter).fetchProfile('a b/c');

      expect(adapter.requests.single.uri.path, '/api/users/a%20b%2Fc/');
    });

    test('a person that does not exist (404) is a notFound problem with the '
        'sentence of the backend', () async {
      final adapter = FakeHttpAdapter.answers(
        404,
        '{"detail": "No User matches the given query."}',
      );

      await expectLater(
        _repositoryWith(adapter).fetchProfile('x'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.notFound,
          ),
        ),
      );
    });

    test('a page of HTML for a 404 (an id that is not an id) is a notFound '
        'problem too', () async {
      final adapter = FakeHttpAdapter.answers(
        404,
        '<html>Page not found</html>',
        'text/html',
      );

      await expectLater(
        _repositoryWith(adapter).fetchProfile('xyz'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.notFound,
          ),
        ),
      );
    });

    test('an answer that is not a profile is an unknown problem', () async {
      for (final body in ['{}', '[]', '"hi"', '{"display_name": "x"}']) {
        await expectLater(
          _repositoryWith(FakeHttpAdapter.answers(200, body)).fetchProfile('u'),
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

    test('a login that is dead (401), a crash (500) and no server are '
        'problems', () async {
      for (final (adapter, kind) in [
        (
          FakeHttpAdapter.answers(401, '{"detail": "no"}'),
          ApiErrorKind.unauthorized,
        ),
        (
          FakeHttpAdapter.answers(
            500,
            '<html>Server Error</html>',
            'text/html',
          ),
          ApiErrorKind.server,
        ),
        (FakeHttpAdapter.down(), ApiErrorKind.noNetwork),
      ]) {
        await expectLater(
          _repositoryWith(adapter).fetchProfile('u'),
          throwsA(isA<ApiException>().having((e) => e.kind, 'kind', kind)),
          reason: '$kind',
        );
      }
    });
  });
}
