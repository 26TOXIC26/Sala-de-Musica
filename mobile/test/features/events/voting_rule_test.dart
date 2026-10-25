import 'package:app/features/events/voting_rule.dart';
import 'package:flutter_test/flutter_test.dart';

// The three voting rules of the Create Room form (mini phase 4.9).

void main() {
  test('there are three rules, in the order of Figma', () {
    expect(VotingRule.values, [
      VotingRule.everyone,
      VotingRule.invitedOnly,
      VotingRule.locationAndTime,
    ]);
  });

  test('the names are the ones of Figma', () {
    expect(VotingRule.everyone.title, 'Everyone in Room');
    expect(VotingRule.invitedOnly.title, 'Invited Circle Only');
    expect(VotingRule.locationAndTime.title, 'Location + Time Restricted');
  });

  test('the small words: Open and Curated; the third has none (no IoT)', () {
    expect(VotingRule.everyone.tag, 'Open');
    expect(VotingRule.invitedOnly.tag, 'Curated');
    expect(VotingRule.locationAndTime.tag, isNull);
  });

  test('the lines say what each rule does', () {
    expect(
      VotingRule.everyone.description,
      'Unrestricted queue submission and voting rights for all connected guests.',
    );
    expect(
      VotingRule.invitedOnly.description,
      'Only invited people can vote on upcoming tracks.',
    );
    expect(
      VotingRule.locationAndTime.description,
      'Only people inside the radius, during the time window, can vote on '
      'upcoming tracks.',
    );
  });

  test('no line talks about hardware', () {
    for (final rule in VotingRule.values) {
      expect(rule.description, isNot(contains('Hardware')));
      expect(rule.description, isNot(contains('IoT')));
    }
  });

  test('everyone: both licenses are off', () {
    expect(VotingRule.everyone.requiresInviteLicense, isFalse);
    expect(VotingRule.everyone.requiresGeoTimeLicense, isFalse);
  });

  test('invited only: the invite license is on, the place license is off', () {
    expect(VotingRule.invitedOnly.requiresInviteLicense, isTrue);
    expect(VotingRule.invitedOnly.requiresGeoTimeLicense, isFalse);
  });

  test(
    'location and time: the place license is on, the invite license is off',
    () {
      expect(VotingRule.locationAndTime.requiresInviteLicense, isFalse);
      expect(VotingRule.locationAndTime.requiresGeoTimeLicense, isTrue);
    },
  );
}
