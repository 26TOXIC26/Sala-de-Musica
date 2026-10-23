import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_controller.dart';
import 'my_profile.dart';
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
  @override
  Future<MyProfile> build() {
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
    state = const AsyncLoading();
    final result = await AsyncValue.guard(repository.fetchMine);
    // The user may have logged out while we waited: the notifier is gone.
    if (!ref.mounted) return;
    state = result;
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
