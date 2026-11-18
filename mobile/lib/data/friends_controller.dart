import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderException;

import 'friends_data.dart';
import 'friends_repository.dart';
import 'friendship.dart';
import 'my_profile_controller.dart';
import 'person.dart';

class FriendsController extends AsyncNotifier<FriendsData> {
  int _builds = 0;

  int _edits = 0;

  @override
  Future<FriendsData> build() async {
    _builds++;
    final String myId;
    try {
      myId = await ref.watch(
        myProfileProvider.selectAsync((profile) => profile.id),
      );
    } on ProviderException catch (problem) {
      var inner = problem;
      while (inner.exception is ProviderException) {
        inner = inner.exception as ProviderException;
      }
      Error.throwWithStackTrace(inner.exception, inner.stackTrace);
    }
    return _load(ref.watch(friendsRepositoryProvider), myId);
  }

  Future<FriendsData> _load(FriendsRepository repository, String myId) async {
    return FriendsData(await repository.fetchFriendships(myId: myId));
  }

  Future<void> sendRequest(Person person) async {
    final build = _builds;
    _edits++;
    final repository = ref.read(friendsRepositoryProvider);
    final myId = ref.read(myProfileProvider).requireValue.id;
    final request = await repository.sendRequest(person.id, myId: myId);
    if (!ref.mounted || build != _builds) return;
    final data = state.value;
    if (data == null) return;
    state = AsyncData(data.withRow(request));
  }

  Future<void> accept(Friendship request) =>
      _answer(request, accept: true, status: FriendshipStatus.accepted);

  Future<void> reject(Friendship request) =>
      _answer(request, accept: false, status: FriendshipStatus.rejected);

  Future<void> _answer(
    Friendship request, {
    required bool accept,
    required FriendshipStatus status,
  }) async {
    final build = _builds;
    _edits++;
    await ref
        .read(friendsRepositoryProvider)
        .answerRequest(request.id, accept: accept);
    if (!ref.mounted || build != _builds) return;
    final data = state.value;
    if (data == null) return;
    state = AsyncData(data.withStatus(request.id, status));
  }

  Future<void> refresh() async {
    final current = state.value;
    if (current == null) return;
    final profile = ref.read(myProfileProvider).value;
    if (profile == null) return;
    final build = _builds;
    final edits = _edits;
    final FriendsData fresh;
    try {
      fresh = await _load(ref.read(friendsRepositoryProvider), profile.id);
    } catch (_) {
      return;
    }
    if (!ref.mounted || build != _builds || edits != _edits) return;
    final now = state.value;
    if (now == null || listEquals(now.rows, fresh.rows)) return;
    state = AsyncData(fresh);
  }

  Future<void> reload() async {
    final build = _builds;
    final repository = ref.read(friendsRepositoryProvider);
    state = const AsyncLoading();
    final result = await AsyncValue.guard(() async {
      if (ref.read(myProfileProvider).hasError) {
        await ref.read(myProfileProvider.notifier).reload();
      } else if (ref.read(myProfileProvider).isLoading) {
        await ref.read(myProfileProvider.future);
      }
      return _load(repository, ref.read(myProfileProvider).requireValue.id);
    });
    if (!ref.mounted || build != _builds) return;
    state = result;
  }
}

final friendsProvider = AsyncNotifierProvider<FriendsController, FriendsData>(
  FriendsController.new,
  retry: (retryCount, error) => null,
);
