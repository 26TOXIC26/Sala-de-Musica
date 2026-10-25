import 'dart:convert';

import 'package:app/core/api/api_client.dart';
import 'package:app/core/api/api_exception.dart';
import 'package:app/data/events_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_auth_backend.dart';
import '../helpers/fake_http_adapter.dart';
import '../helpers/pump_app.dart';

// The calls about events (mini phase 4.6).

EventsRepository _repositoryWith(FakeHttpAdapter adapter) {
  final dio = createDio(
    serverAddress: 'http://localhost:8000',
    clientInfo: fakeClientInfo,
    adapter: adapter,
  );
  return EventsRepository(dio);
}

void main() {
  test('fetchEvents asks GET events/ and gives the events', () async {
    final adapter = FakeHttpAdapter(
      (options) async => jsonAnswer(jsonEncode([sampleEvent()]), 200),
    );

    final events = await _repositoryWith(adapter).fetchEvents();

    final request = adapter.requests.single;
    expect(request.method, 'GET');
    expect(request.uri.toString(), 'http://localhost:8000/api/events/');
    expect(events, hasLength(1));
    expect(events.single.title, '42 School Rooftop Party');
  });

  test('fetchInvitations asks GET events/invitations/', () async {
    final adapter = FakeHttpAdapter(
      (options) async => jsonAnswer(
        jsonEncode([sampleEvent(id: 'i1', title: 'Midnight Grooves')]),
        200,
      ),
    );

    final events = await _repositoryWith(adapter).fetchInvitations();

    expect(
      adapter.requests.single.uri.toString(),
      'http://localhost:8000/api/events/invitations/',
    );
    expect(events.single.title, 'Midnight Grooves');
  });

  test('an empty list is no event', () async {
    final repository = _repositoryWith(FakeHttpAdapter.answers(200, '[]'));

    expect(await repository.fetchEvents(), isEmpty);
    expect(await repository.fetchInvitations(), isEmpty);
  });

  test('a row with no id is left out; the others stay, in order', () async {
    final rows = [
      sampleEvent(id: 'a', title: 'A'),
      {'title': 'No id'},
      'junk',
      sampleEvent(id: 'b', title: 'B'),
    ];
    final repository = _repositoryWith(
      FakeHttpAdapter((options) async => jsonAnswer(jsonEncode(rows), 200)),
    );

    final events = await repository.fetchEvents();

    expect(events.map((event) => event.title), ['A', 'B']);
  });

  test('a login that is dead (401) says so', () async {
    final repository = _repositoryWith(
      FakeHttpAdapter.answers(401, '{"detail": "Given token not valid"}'),
    );

    for (final call in [repository.fetchEvents, repository.fetchInvitations]) {
      await expectLater(
        call(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.unauthorized,
          ),
        ),
      );
    }
  });

  test('a crash of the backend (500) is a server problem', () async {
    final repository = _repositoryWith(
      FakeHttpAdapter.answers(500, '<html>Server Error</html>', 'text/html'),
    );

    await expectLater(
      repository.fetchEvents(),
      throwsA(
        isA<ApiException>().having((e) => e.kind, 'kind', ApiErrorKind.server),
      ),
    );
  });

  test('no server: the exception says so', () async {
    await expectLater(
      _repositoryWith(FakeHttpAdapter.down()).fetchInvitations(),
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
        _repositoryWith(FakeHttpAdapter.answers(200, body)).fetchEvents(),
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
