import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/photos/photo_picker.dart';
import 'auth_controller.dart';
import 'my_profile.dart';
import 'plan.dart';
import 'profile_repository.dart';

class MyProfileController extends AsyncNotifier<MyProfile> {
  int _builds = 0;

  @override
  Future<MyProfile> build() {
    _builds++;
    ref.watch(
      authControllerProvider.select((session) => session.value != null),
    );
    return ref.watch(profileRepositoryProvider).fetchMine();
  }

  Future<void> reload() async {
    final repository = ref.read(profileRepositoryProvider);
    final build = _builds;
    state = const AsyncLoading();
    final result = await AsyncValue.guard(repository.fetchMine);
    if (!ref.mounted || build != _builds) return;
    state = result;
  }

  Future<void> save(Map<String, Object?> changes) {
    return _keep((repository) => repository.updateMine(changes));
  }

  Future<void> setPhoto(PickedPhoto photo) {
    return _keep((repository) => repository.uploadAvatar(photo));
  }

  Future<void> removePhoto() {
    return _keep((repository) => repository.removeAvatar());
  }

  Future<void> switchPlan(Plan plan) async {
    if (state.isLoading) {
      try {
        await future;
      } catch (_) {}
    }
    await _keep((repository) => repository.changePlan(plan));
  }

  Future<void> _keep(
    Future<MyProfile> Function(ProfileRepository repository) call,
  ) async {
    final build = _builds;
    final saved = await call(ref.read(profileRepositoryProvider));
    if (!ref.mounted || build != _builds) return;
    state = AsyncData(saved);
  }
}

final myProfileProvider = AsyncNotifierProvider<MyProfileController, MyProfile>(
  MyProfileController.new,
  retry: (retryCount, error) => null,
);
