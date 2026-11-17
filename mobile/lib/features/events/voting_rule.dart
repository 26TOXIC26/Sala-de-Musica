/// What a private room says about voting. A private room has no rule to choose: only the
/// invited people can find it, and every one of them votes, with no exception.
const String privateRoomVotingText =
    'Everyone in the room can vote on upcoming tracks, with no exception.';

/// Who can vote in a room. The three rules of the Create Room form (Figma `1:1237`):
/// each one is a choice of the two licenses of the event (`POST events/`).
enum VotingRule {
  /// Every guest can vote. (Both licenses are off.)
  everyone(
    title: 'Everyone in Room',
    tag: 'Open',
    description: 'Unrestricted queue submission and voting rights for all connected guests.',
  ),

  /// Only the invited people can vote. (`requires_invite_license`.)
  invitedOnly(
    title: 'Invited Circle Only',
    tag: 'Curated',
    description: 'Only invited people can vote on upcoming tracks.',
  ),

  /// Only the people who are in the venue, in the time window, can vote.
  /// (`requires_geo_time_license`, with a place and a radius.)
  locationAndTime(
    title: 'Location + Time Restricted',
    tag: null,
    description:
        'Only people inside the radius, during the time window, can vote on '
        'upcoming tracks.',
  );

  const VotingRule({
    required this.title,
    required this.tag,
    required this.description,
  });

  /// The name of the rule.
  final String title;

  /// The small word on the right of the name, or `null` (Figma has *IoT Active* on
  /// the third rule: the backend has no IoT, so it is not drawn).
  final String? tag;

  /// One or two lines that say what the rule does.
  final String description;

  /// The value of `requires_invite_license` for this rule.
  bool get requiresInviteLicense => this == VotingRule.invitedOnly;

  /// The value of `requires_geo_time_license` for this rule.
  bool get requiresGeoTimeLicense => this == VotingRule.locationAndTime;
}
