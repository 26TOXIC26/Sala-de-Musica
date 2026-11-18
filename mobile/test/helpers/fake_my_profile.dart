import 'dart:async';

import 'package:app/data/my_profile.dart';
import 'package:app/data/my_profile_controller.dart';
import 'package:app/data/token_store.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import 'memory_token_store.dart';

class _Nobody extends MyProfileController {
  @override
  Future<MyProfile> build() => Completer<MyProfile>().future;
}

final Override profileNeverComes = myProfileProvider.overrideWith(_Nobody.new);

final List<Override> noProfile = [
  profileNeverComes,
  tokenStoreProvider.overrideWithValue(MemoryTokenStore(null)),
];
