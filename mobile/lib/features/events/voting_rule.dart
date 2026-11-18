const String privateRoomVotingText =
    'Everyone in the room can vote on upcoming tracks, with no exception.';

enum VotingRule {
  everyone(
    title: 'Everyone in Room',
    tag: 'Open',
    description: 'Unrestricted queue submission and voting rights for all connected guests.',
  ),

  invitedOnly(
    title: 'Invited Circle Only',
    tag: 'Curated',
    description: 'Only invited people can vote on upcoming tracks.',
  ),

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

  final String title;

  final String? tag;

  final String description;

  bool get requiresInviteLicense => this == VotingRule.invitedOnly;

  bool get requiresGeoTimeLicense => this == VotingRule.locationAndTime;
}
