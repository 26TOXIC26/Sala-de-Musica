import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/photos/photo_picker.dart';
import 'auth_controller.dart';
import 'my_profile.dart';
import 'plan.dart';
import 'profile_repository.dart';

/// The profile of the user who is logged in, loaded from the backend.
///
/// The state is an `AsyncValue`: *loading* while the call runs, *data* when the
/// profile is there, *error* (an `ApiException`) when it failed. The Profile page
/// draws the 3 cases, and *Try again* calls [reload].
///
/// It loads the first time that somebody asks for it (the Profile tab), and it
/// stays in memory, so changing tabs does not call the backend again.
class MyProfileController extends AsyncNotifier<MyProfile> {
  /// How many times [build] ran. `ref.mounted` is still true after a new build,
  /// so a call that started for the first user (or for the first server) could
  /// put its answer in the state of the second one. A call keeps the number of
  /// the build that it started in and drops its answer when the number moved.
  int _builds = 0;

  @override
  Future<MyProfile> build() {
    _builds++;
    // Only *who is logged in* matters here, so a renewed token (which changes
    // the session every hour) does not load the profile again. A log out and a
    // new log in do: the profile of the first user must never be shown to the
    // second one.
    ref.watch(
      authControllerProvider.select((session) => session.value != null),
    );
    // The address of the server can change in Settings: the repository follows.
    return ref.watch(profileRepositoryProvider).fetchMine();
  }

  /// Loads the profile again (the button *Try again*).
  Future<void> reload() async {
    final repository = ref.read(profileRepositoryProvider);
    final build = _builds;
    state = const AsyncLoading();
    final result = await AsyncValue.guard(repository.fetchMine);
    // The user may have logged out while we waited (the notifier is gone, or it
    // was built again for the next user): the answer is not for this profile.
    if (!ref.mounted || build != _builds) return;
    state = result;
  }

  /// Saves [changes] (see [ProfileRepository.updateMine]) and keeps the profile
  /// that the backend answers, so every page shows it at once, with no second
  /// call. A problem is thrown to the caller (the Edit profile page shows it) and
  /// the profile that we have does not change.
  Future<void> save(Map<String, Object?> changes) {
    return _keep((repository) => repository.updateMine(changes));
  }

  /// Sends a new profile photo (see [ProfileRepository.uploadAvatar]) and keeps the profile
  /// that the backend answers, so the picture of the user changes everywhere at once (the
  /// header of the tabs, the Profile tab). A problem is thrown to the caller.
  Future<void> setPhoto(PickedPhoto photo) {
    return _keep((repository) => repository.uploadAvatar(photo));
  }

  /// Removes the profile photo (see [ProfileRepository.removeAvatar]).
  Future<void> removePhoto() {
    return _keep((repository) => repository.removeAvatar());
  }

  /// Switches the offer, Free or Premium (see [ProfileRepository.changePlan]; bonus VI.3), and
  /// keeps the profile that the backend answers, so Settings, the Profile tab and the pages that
  /// meet a Premium feature all know the new offer at once. A problem is thrown to the caller.
  ///
  /// When the profile is still loading for the first time, the switch waits for it: an answer
  /// that was made before the switch must not come after it and put the old offer back.
  Future<void> switchPlan(Plan plan) async {
    if (state.isLoading) {
      try {
        await future;
      } catch (_) {
        // The first load failed: the switch tells its own problem if the server is still out of
        // reach.
      }
    }
    await _keep((repository) => repository.changePlan(plan));
  }

  /// Makes a call that answers with the whole profile and keeps that profile.
  Future<void> _keep(
    Future<MyProfile> Function(ProfileRepository repository) call,
  ) async {
    final build = _builds;
    final saved = await call(ref.read(profileRepositoryProvider));
    // The user may have logged out while we waited: the profile of the first
    // user must never be shown to the second one.
    if (!ref.mounted || build != _builds) return;
    state = AsyncData(saved);
  }
}

/// The profile of the user, for a page to watch (`ref.watch(myProfileProvider)`).
///
/// `retry: null` turns off a habit of Riverpod 3: a provider that fails is built
/// again by itself, up to 10 times, with longer and longer waits. Here the user
/// must see the problem at once and decide (*Try again*): a backend that is off
/// would keep the spinner on the screen for half a minute.
final myProfileProvider = AsyncNotifierProvider<MyProfileController, MyProfile>(
  MyProfileController.new,
  retry: (retryCount, error) => null,
);
