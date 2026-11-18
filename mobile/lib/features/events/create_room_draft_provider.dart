import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/clock/clock.dart';
import '../../core/location/distance.dart';
import '../../data/auth_controller.dart';
import 'create_room_draft.dart';
import 'voting_rule.dart';

class CreateRoomDraftNotifier extends Notifier<CreateRoomDraft> {
  @override
  CreateRoomDraft build() {
    ref.watch(
      authControllerProvider.select((session) => session.value != null),
    );
    final now = ref.read(clockProvider)();
    final start = DateTime(now.year, now.month, now.day, now.hour + 1);
    return CreateRoomDraft(
      start: start,
      end: start.add(const Duration(hours: 5)),
    );
  }

  void setTitle(String title) => state = state.copyWith(title: title);

  void setDescription(String description) {
    state = state.copyWith(description: description);
  }

  void setStart(DateTime start) {
    final length = state.end.difference(state.start);
    final kept = length > Duration.zero ? length : const Duration(hours: 5);
    state = state.copyWith(start: start, end: start.add(kept));
  }

  void setEnd(DateTime end) => state = state.copyWith(end: end);

  void setPublic(bool isPublic) => state = state.copyWith(isPublic: isPublic);

  void setRule(VotingRule rule) => state = state.copyWith(rule: rule);

  void setRadius(double meters) => state = state.copyWith(radiusMeters: meters);

  void setPosition(GeoPoint position) {
    state = state.copyWith(position: position);
  }

  void clearPosition() => state = state.withoutPosition();
}

final createRoomDraftProvider =
    NotifierProvider<CreateRoomDraftNotifier, CreateRoomDraft>(
      CreateRoomDraftNotifier.new,
    );
