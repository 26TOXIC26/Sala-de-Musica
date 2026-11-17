import 'dart:async';
import 'dart:convert';

import 'package:app/core/api/api_exception.dart';
import 'package:app/data/my_profile.dart';
import 'package:app/data/my_profile_controller.dart';
import 'package:app/data/plan.dart';
import 'package:app/data/profile_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_auth_backend.dart';
import '../helpers/offline_world.dart';

// The two offers, Free and Premium (bonus VI.3, free vs paid): the plan in the profile, the refusal
// that says *Premium only*, the call that switches, and the controller that keeps the answer.

void main() {
  group('Plan', () {
    test('has the names of the API and the names for the user', () {
      expect(Plan.free.apiName, 'FREE');
      expect(Plan.premium.apiName, 'PREMIUM');
      expect(Plan.free.label, 'Free');
      expect(Plan.premium.label, 'Premium');
    });

    test('is read from the name of the API, and from nothing else', () {
      expect(Plan.fromApi('FREE'), Plan.free);
      expect(Plan.fromApi('PREMIUM'), Plan.premium);
      for (final other in [null, '', 'premium', 'GOLD', 7, true]) {
        expect(Plan.fromApi(other), isNull, reason: '$other');
      }
    });
  });

  group('the plan in the profile', () {
    Map<String, Object?> body([Object? plan = 'PREMIUM']) => {
      ...sampleProfile(),
      'plan': plan,
    };

    test('is read from the answer', () {
      expect(MyProfile.fromAnswer(body('FREE'))!.plan, Plan.free);
      expect(MyProfile.fromAnswer(body('PREMIUM'))!.plan, Plan.premium);
    });

    test('is unknown when the backend says nothing or something strange', () {
      expect(MyProfile.fromAnswer(sampleProfile())!.plan, isNull);
      expect(MyProfile.fromAnswer(body('GOLD'))!.plan, isNull);
      expect(MyProfile.fromAnswer(body(null))!.plan, isNull);
    });

    test('is part of what makes two profiles the same', () {
      final free = MyProfile.fromAnswer(body('FREE'))!;
      final also = MyProfile.fromAnswer(body('FREE'))!;
      final premium = MyProfile.fromAnswer(body('PREMIUM'))!;

      expect(free, also);
      expect(free.hashCode, also.hashCode);
      expect(free, isNot(premium));
    });
  });

  group('a refusal that says Premium only', () {
    test('is a 403 with the code premium_required, and keeps the sentence', () {
      final problem = ApiException.fromResponse(
        statusCode: 403,
        body: {
          'error': 'Only Premium members can limit editing to invited people.',
          'code': 'premium_required',
        },
      );

      expect(problem.premiumRequired, isTrue);
      expect(problem.kind, ApiErrorKind.forbidden);
      expect(
        problem.message,
        'Only Premium members can limit editing to invited people.',
      );
    });

    test('is not a plain 403, nor another code, nor another status', () {
      expect(
        ApiException.fromResponse(
          statusCode: 403,
          body: {'error': 'Only the playlist creator can invite members.'},
        ).premiumRequired,
        isFalse,
      );
      expect(
        ApiException.fromResponse(
          statusCode: 403,
          body: {'error': 'x', 'code': 'something_else'},
        ).premiumRequired,
        isFalse,
      );
      expect(
        ApiException.fromResponse(
          statusCode: 400,
          body: {'error': 'x', 'code': 'premium_required'},
        ).premiumRequired,
        isFalse,
      );
      expect(
        ApiException.fromResponse(statusCode: 500).premiumRequired,
        isFalse,
      );
    });
  });

  group('ProfileRepository.changePlan', () {
    test(
      'asks POST users/me/plan/ and gives the profile with the new plan',
      () async {
        final world = await startOfflineWorld();
        final repository = world.container.read(profileRepositoryProvider);

        final profile = await repository.changePlan(Plan.premium);

        expect(world.backend.planCalls, ['PREMIUM']);
        expect(profile.plan, Plan.premium);
        expect(profile.displayName, 'Maya Lin');
      },
    );

    test('says the problem of the backend', () async {
      final world = await startOfflineWorld();
      world.backend.planAnswer = (options) async =>
          jsonAnswer('{"plan": ["\\"GOLD\\" is not a valid choice."]}', 400);

      await expectLater(
        world.container.read(profileRepositoryProvider).changePlan(Plan.free),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.invalid,
          ),
        ),
      );
    });

    test('is a problem when the answer is not a profile', () async {
      final world = await startOfflineWorld();
      world.backend.planAnswer = (options) async => jsonAnswer('{}', 200);

      await expectLater(
        world.container.read(profileRepositoryProvider).changePlan(Plan.free),
        throwsA(isA<ApiException>()),
      );
    });
  });

  group('MyProfileController.switchPlan', () {
    test(
      'keeps the profile that the backend answers, so every page knows',
      () async {
        final world = await startOfflineWorld();
        world.backend.profile = {...world.backend.profile, 'plan': 'FREE'};
        world.container.listen(myProfileProvider, (_, _) {});
        await world.container.read(myProfileProvider.future);
        expect(world.container.read(myProfileProvider).value!.plan, Plan.free);

        await world.container
            .read(myProfileProvider.notifier)
            .switchPlan(Plan.premium);
        expect(
          world.container.read(myProfileProvider).value!.plan,
          Plan.premium,
        );

        await world.container
            .read(myProfileProvider.notifier)
            .switchPlan(Plan.free);
        expect(world.container.read(myProfileProvider).value!.plan, Plan.free);
        expect(world.backend.planCalls, ['PREMIUM', 'FREE']);
      },
    );

    test('throws the problem and keeps the plan that the user had', () async {
      final world = await startOfflineWorld();
      world.backend.profile = {...world.backend.profile, 'plan': 'FREE'};
      world.container.listen(myProfileProvider, (_, _) {});
      await world.container.read(myProfileProvider.future);
      world.backend.planAnswer = (options) async =>
          jsonAnswer('{"detail": "boom"}', 500);

      await expectLater(
        world.container
            .read(myProfileProvider.notifier)
            .switchPlan(Plan.premium),
        throwsA(isA<ApiException>()),
      );

      expect(world.container.read(myProfileProvider).value!.plan, Plan.free);
    });

    test('waits for the first load, so the old plan does not come back after the switch', () async {
      final world = await startOfflineWorld();
      world.backend.profile = {...world.backend.profile, 'plan': 'FREE'};
      final old = jsonEncode(world.backend.profile);
      final gate = Completer<void>();
      // The first load is slow: its answer (the old plan) would come after the switch.
      world.backend.profileAnswer = (options) async {
        await gate.future;
        return jsonAnswer(old, 200);
      };
      world.container.listen(myProfileProvider, (_, _) {});
      final notifier = world.container.read(myProfileProvider.notifier);

      final switching = notifier.switchPlan(Plan.premium);
      await pumpEventQueue();
      expect(world.backend.planCalls, isEmpty, reason: 'it waits for the load');
      gate.complete();
      await switching;

      expect(world.backend.planCalls, ['PREMIUM']);
      expect(world.container.read(myProfileProvider).value!.plan, Plan.premium);
    });
  });
}
