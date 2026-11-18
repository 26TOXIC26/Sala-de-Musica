import 'dart:async';

import 'package:app/data/my_profile.dart';
import 'package:app/data/my_profile_controller.dart';
import 'package:app/data/token_store.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import 'memory_token_store.dart';

// What a widget test needs when it pumps a bar or a page by itself (no `pumpApp`, no fake backend). The top bars show
// the picture of the user (`MyProfileButton`): the button asks if somebody is logged in, then reads the profile. With
// the real providers it would read the storage of the phone (a timer that is still pending at the end of the test)
// and call the network.

/// A profile that never comes.
class _Nobody extends MyProfileController {
  @override
  Future<MyProfile> build() => Completer<MyProfile>().future;
}

/// The override of a test that does not care about the profile, when the test gives its own login already.
final Override profileNeverComes = myProfileProvider.overrideWith(_Nobody.new);

/// The overrides of a test that pumps a bar or a page by itself: nobody is logged in, and no profile comes. The
/// button *Profile* shows the person of the design.
final List<Override> noProfile = [
  profileNeverComes,
  tokenStoreProvider.overrideWithValue(MemoryTokenStore(null)),
];
