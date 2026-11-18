import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_exception.dart';
import 'auth_controller.dart';
import 'auth_repository.dart';
import 'social_sign_in_cancelled.dart';
import 'social_token_source.dart';

@immutable
class LinkedAccounts {
  const LinkedAccounts({this.providers = const [], this.googleEmail});

  static const none = LinkedAccounts();

  final List<String> providers;

  final String? googleEmail;

  bool get google => providers.contains('google');

  factory LinkedAccounts.fromUser(Object? user) {
    if (user is! Map) return none;
    final names = user['linked_providers'];
    final accounts = user['linked_accounts'];
    String? googleEmail;
    if (accounts is List) {
      for (final account in accounts) {
        if (account is Map && account['provider'] == 'google') {
          final email = account['email'];
          if (email is String && email.isNotEmpty) {
            googleEmail = email;
            break;
          }
        }
      }
    }
    return LinkedAccounts(
      providers: names is List ? [for (final name in names) ?_text(name)] : [],
      googleEmail: googleEmail,
    );
  }

  static String? _text(Object? value) =>
      value is String && value.isNotEmpty ? value : null;

  @override
  bool operator ==(Object other) =>
      other is LinkedAccounts &&
      listEquals(other.providers, providers) &&
      other.googleEmail == googleEmail;

  @override
  int get hashCode => Object.hash(Object.hashAll(providers), googleEmail);
}

enum LinkOutcome { linked, unavailable, failed, cancelled }

@immutable
class LinkResult {
  const LinkResult(this.outcome, [this.message]);

  final LinkOutcome outcome;

  final String? message;
}

class LinkedAccountsController extends AsyncNotifier<LinkedAccounts> {
  @override
  Future<LinkedAccounts> build() async {
    final signedIn = ref.watch(
      authControllerProvider.select((session) => session.value != null),
    );
    if (!signedIn) return LinkedAccounts.none;
    return ref.read(authRepositoryProvider).fetchLinkedAccounts();
  }

  Future<LinkResult> linkGoogle({String? token, String? myEmail}) async {
    String? idToken = token;
    if (idToken == null) {
      final source = ref.read(socialTokenSourceProvider);
      try {
        idToken = source is DevSocialTokenSource && myEmail != null
            ? await DevSocialTokenSource(email: myEmail).tokenFor('google')
            : await source.tokenFor('google');
      } on SocialSignInCancelled {
        return const LinkResult(LinkOutcome.cancelled);
      } catch (_) {
        return const LinkResult(
          LinkOutcome.failed,
          'Could not start the link with Google. Try again.',
        );
      }
      if (idToken == null) {
        return const LinkResult(
          LinkOutcome.unavailable,
          'Google is not available in this version yet.',
        );
      }
    }
    try {
      final linked = await ref
          .read(authRepositoryProvider)
          .linkSocial(provider: 'google', token: idToken);
      if (ref.mounted) state = AsyncData(linked);
      return const LinkResult(LinkOutcome.linked, 'Google account linked.');
    } catch (error) {
      final problem = ApiException.from(error);
      final message = problem.kind != ApiErrorKind.invalid
          ? problem.message
          : problem.message.contains('another profile')
          ? 'This Google account is already linked to another Sala de Musica account.'
          : 'Could not link Google. Try again.';
      return LinkResult(LinkOutcome.failed, message);
    }
  }
}

final linkedAccountsProvider =
    AsyncNotifierProvider.autoDispose<LinkedAccountsController, LinkedAccounts>(
      LinkedAccountsController.new,
    );
