import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/clock/clock.dart';
import '../../core/location/distance.dart';
import '../../data/auth_controller.dart';
import 'create_room_draft.dart';
import 'voting_rule.dart';

/// The draft of the room that the user is making ([CreateRoomDraft]). It lives as long
/// as the app runs, so a user who goes to the review page and comes back with *Edit*
/// (or closes the page and opens it again) finds what they typed. It starts again for
/// another user: the draft of the first user is never shown to the second one.
///
/// A new draft starts at the next full hour and closes 5 hours later (the evening of
/// Figma, 8 PM to 1 AM), public, for everyone, with a radius of 50 meters, with no place.
class CreateRoomDraftNotifier extends Notifier<CreateRoomDraft> {
  @override
  CreateRoomDraft build() {
    // Only *who is logged in* matters (a renewed token does not start a new draft).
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

  /// A new start. The event keeps its length: the close moves with the start.
  void setStart(DateTime start) {
    final length = state.end.difference(state.start);
    final kept = length > Duration.zero ? length : const Duration(hours: 5);
    state = state.copyWith(start: start, end: start.add(kept));
  }

  /// A new close. It may be wrong (before the start): [CreateRoomDraft.problems] says it.
  void setEnd(DateTime end) => state = state.copyWith(end: end);

  void setPublic(bool isPublic) => state = state.copyWith(isPublic: isPublic);

  void setRule(VotingRule rule) => state = state.copyWith(rule: rule);

  void setRadius(double meters) => state = state.copyWith(radiusMeters: meters);

  void setPosition(GeoPoint position) {
    state = state.copyWith(position: position);
  }

  /// Takes the place away.
  void clearPosition() => state = state.withoutPosition();
}

/// The draft of the room, for a page to watch and change.
final createRoomDraftProvider =
    NotifierProvider<CreateRoomDraftNotifier, CreateRoomDraft>(
      CreateRoomDraftNotifier.new,
    );
