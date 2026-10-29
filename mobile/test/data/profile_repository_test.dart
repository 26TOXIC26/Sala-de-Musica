import 'dart:typed_data';

import 'package:app/core/api/api_client.dart';
import 'package:app/core/api/api_exception.dart';
import 'package:app/core/photos/photo_picker.dart';
import 'package:app/data/my_profile.dart';
import 'package:app/data/profile_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_auth_backend.dart';
import '../helpers/fake_http_adapter.dart';
import '../helpers/pump_app.dart';

/// A [ProfileRepository] that talks to a fake network.
ProfileRepository _repositoryWith(FakeHttpAdapter adapter) {
  final dio = createDio(
    serverAddress: 'http://localhost:8000',
    clientInfo: fakeClientInfo,
    adapter: adapter,
  );
  return ProfileRepository(dio);
}

void main() {
  group('fetchMine', () {
    test('asks GET users/me/ and gives the profile', () async {
      final adapter = FakeHttpAdapter(
        (options) async => jsonAnswer(
          '{"id": "u1", "email": "alice@42.fr", "display_name": "Alice", '
          '"avatar_url": null, "public_bio": "Hello", '
          '"friends_only_bio": null, "private_notes": null, '
          '"music_preferences": ["Jazz"], "date_joined": "2026-10-18"}',
          200,
        ),
      );

      final profile = await _repositoryWith(adapter).fetchMine();

      final request = adapter.requests.single;
      expect(request.method, 'GET');
      expect(request.uri.toString(), 'http://localhost:8000/api/users/me/');
      expect(
        profile,
        const MyProfile(
          id: 'u1',
          email: 'alice@42.fr',
          displayName: 'Alice',
          publicBio: 'Hello',
          musicPreferences: ['Jazz'],
        ),
      );
    });

    test('a login that is dead (401) says so', () async {
      final adapter = FakeHttpAdapter.answers(
        401,
        '{"detail": "Given token not valid for any token type"}',
      );

      await expectLater(
        _repositoryWith(adapter).fetchMine(),
        throwsA(
          isA<ApiException>()
              .having((e) => e.kind, 'kind', ApiErrorKind.unauthorized)
              .having((e) => e.message, 'message', 'Please log in again.'),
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
        _repositoryWith(adapter).fetchMine(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.server,
          ),
        ),
      );
    });

    test('no server: the exception says so', () async {
      await expectLater(
        _repositoryWith(FakeHttpAdapter.down()).fetchMine(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.noNetwork,
          ),
        ),
      );
    });

    test('an answer that is not a profile is an unknown problem', () async {
      for (final body in ['{}', '[]', '{"ok": true}', '"hello"']) {
        final adapter = FakeHttpAdapter.answers(200, body);

        await expectLater(
          _repositoryWith(adapter).fetchMine(),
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
  });

  group('updateMine', () {
    const answerBody =
        '{"id": "u1", "email": "alice@42.fr", "display_name": "Alice W", '
        '"avatar_url": "https://example.com/a.png", "public_bio": "Hi", '
        '"friends_only_bio": null, "private_notes": "", '
        '"music_preferences": ["House", "Jazz"], "date_joined": "2026-10-18"}';

    test('sends PATCH users/me/ with only the changes, and gives the whole '
        'profile that the backend answers', () async {
      final adapter = FakeHttpAdapter((options) async {
        return jsonAnswer(answerBody, 200);
      });

      final profile = await _repositoryWith(adapter).updateMine({
        'display_name': 'Alice W',
        'music_preferences': ['House', 'Jazz'],
      });

      final request = adapter.requests.single;
      expect(request.method, 'PATCH');
      expect(request.uri.toString(), 'http://localhost:8000/api/users/me/');
      expect(request.data, {
        'display_name': 'Alice W',
        'music_preferences': ['House', 'Jazz'],
      });
      expect(
        profile,
        const MyProfile(
          id: 'u1',
          email: 'alice@42.fr',
          displayName: 'Alice W',
          avatarUrl: 'https://example.com/a.png',
          publicBio: 'Hi',
          musicPreferences: ['House', 'Jazz'],
        ),
      );
    });

    test(
      'a field that is null is sent as null (a picture that is removed)',
      () async {
        final adapter = FakeHttpAdapter((options) async {
          return jsonAnswer(answerBody, 200);
        });

        await _repositoryWith(adapter).updateMine({'avatar_url': null});

        expect(adapter.requests.single.data, {'avatar_url': null});
      },
    );

    test('a refused field (400) gives the message of each field', () async {
      final adapter = FakeHttpAdapter.answers(
        400,
        '{"display_name": ["This field may not be blank."], '
        '"avatar_url": ["Enter a valid URL."]}',
      );

      await expectLater(
        _repositoryWith(adapter).updateMine({'display_name': ''}),
        throwsA(
          isA<ApiException>()
              .having((e) => e.kind, 'kind', ApiErrorKind.invalid)
              .having((e) => e.fieldErrors, 'fieldErrors', {
                'display_name': 'This field may not be blank.',
                'avatar_url': 'Enter a valid URL.',
              }),
        ),
      );
    });

    test('a login that is dead (401) says so', () async {
      final adapter = FakeHttpAdapter.answers(
        401,
        '{"detail": "Given token not valid for any token type"}',
      );

      await expectLater(
        _repositoryWith(adapter).updateMine({'public_bio': 'x'}),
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
        _repositoryWith(adapter).updateMine({'public_bio': 'x'}),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.server,
          ),
        ),
      );
    });

    test('no server: the exception says so', () async {
      await expectLater(
        _repositoryWith(FakeHttpAdapter.down()).updateMine({'public_bio': 'x'}),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.noNetwork,
          ),
        ),
      );
    });

    test('an answer that is not a profile is an unknown problem', () async {
      for (final body in ['{}', '[]', '{"ok": true}', '"hello"']) {
        final adapter = FakeHttpAdapter.answers(200, body);

        await expectLater(
          _repositoryWith(adapter).updateMine({'public_bio': 'x'}),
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
  });

  group('uploadAvatar', () {
    const photo = _Photo();

    test('asks PUT users/me/avatar/ with a form that has the file', () async {
      final adapter = FakeHttpAdapter(
        (options) async => jsonAnswer(_profileWithPhoto, 200),
      );

      final profile = await _repositoryWith(adapter).uploadAvatar(photo.picked);

      final request = adapter.requests.single;
      expect(request.method, 'PUT');
      expect(
        request.uri.toString(),
        'http://localhost:8000/api/users/me/avatar/',
      );
      final form = request.data as FormData;
      expect(form.files, hasLength(1));
      expect(form.files.single.key, 'avatar');
      expect(form.files.single.value.filename, 'me.jpg');
      expect(form.files.single.value.length, 3);
      expect(
        request.headers['content-type'] ?? request.contentType,
        contains('multipart/form-data'),
      );
      expect(profile.avatarUrl, 'http://localhost:8000/media/avatars/aaaa.jpg');
      expect(profile.displayName, 'Alice');
    });

    test('a phone that gives no name sends a name', () async {
      final adapter = FakeHttpAdapter(
        (options) async => jsonAnswer(_profileWithPhoto, 200),
      );

      await _repositoryWith(
        adapter,
      ).uploadAvatar(PickedPhoto(bytes: Uint8List.fromList([1]), fileName: ''));

      final form = adapter.requests.single.data as FormData;
      expect(form.files.single.value.filename, 'photo.jpg');
    });

    test('a file that is not a picture (400) says why', () async {
      final adapter = FakeHttpAdapter.answers(
        400,
        '{"avatar": ["This file is not a picture. Use a JPEG, PNG, WebP or GIF."]}',
      );

      await expectLater(
        _repositoryWith(adapter).uploadAvatar(photo.picked),
        throwsA(
          isA<ApiException>()
              .having((e) => e.kind, 'kind', ApiErrorKind.invalid)
              .having(
                (e) => e.fieldErrors['avatar'],
                'the sentence of the backend',
                'This file is not a picture. Use a JPEG, PNG, WebP or GIF.',
              ),
        ),
      );
    });

    test('a backend that is off is a network problem', () async {
      await expectLater(
        _repositoryWith(FakeHttpAdapter.down()).uploadAvatar(photo.picked),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.noNetwork,
          ),
        ),
      );
    });

    test('an answer that is not a profile is an unknown problem', () async {
      await expectLater(
        _repositoryWith(FakeHttpAdapter.answers(200, '{}'))
            .uploadAvatar(photo.picked),
        throwsA(isA<ApiException>()),
      );
    });
  });

  group('removeAvatar', () {
    test('asks DELETE users/me/avatar/ and gives the profile', () async {
      final adapter = FakeHttpAdapter(
        (options) async => jsonAnswer(
          '{"id": "u1", "email": "alice@42.fr", "display_name": "Alice", '
          '"avatar_url": null}',
          200,
        ),
      );

      final profile = await _repositoryWith(adapter).removeAvatar();

      final request = adapter.requests.single;
      expect(request.method, 'DELETE');
      expect(
        request.uri.toString(),
        'http://localhost:8000/api/users/me/avatar/',
      );
      expect(profile.avatarUrl, isNull);
    });

    test('a dead login (401) says so', () async {
      await expectLater(
        _repositoryWith(FakeHttpAdapter.answers(401, '{"detail": "x"}'))
            .removeAvatar(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.unauthorized,
          ),
        ),
      );
    });
  });
}

/// The profile that the backend answers after a new photo.
const _profileWithPhoto =
    '{"id": "u1", "email": "alice@42.fr", "display_name": "Alice", '
    '"avatar_url": "http://localhost:8000/media/avatars/aaaa.jpg"}';

/// A photo of 3 bytes.
class _Photo {
  const _Photo();

  PickedPhoto get picked =>
      PickedPhoto(bytes: Uint8List.fromList([1, 2, 3]), fileName: 'me.jpg');
}
