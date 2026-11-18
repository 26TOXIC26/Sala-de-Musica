import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_exception.dart';
import 'auth_controller.dart';
import 'auth_repository.dart';
import 'social_sign_in_cancelled.dart';
import 'social_token_source.dart';

/// The social accounts (Google) that are linked to the account of the user, as the backend says them
/// (`linked_providers` and `linked_accounts` of `GET auth/me/`, and of the answer of a link).
@immutable
class LinkedAccounts {
  const LinkedAccounts({this.providers = const [], this.googleEmail});

  /// No account is linked (and what a signed-out user has).
  static const none = LinkedAccounts();

  /// The names of the linked providers, for example `['google']`.
  final List<String> providers;

  /// The email of the linked Google account, or `null` when the backend does not know it (an account
  /// linked before the backend kept it).
  final String? googleEmail;

  /// Is a Google account linked?
  bool get google => providers.contains('google');

  /// Reads the user of an answer of the backend (`{..., linked_providers: [...], linked_accounts:
  /// [{provider, email}]}`). Anything that does not look right counts as nothing linked.
  factory LinkedAccounts.fromUser(Object? user) {
    if (user is! Map) return none;
    final names = user['linked_providers'];
    final accounts = user['linked_accounts'];
    String? googleEmail;
    if (accounts is List) {
      for (final account in accounts) {
        if (account is Map && account['provider'] == 'google') {
          final email = account['email'];
          // The first Google account that has an email (most users have one Google account).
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

/// How a try to link Google ended.
enum LinkOutcome {
  /// The backend linked the Google account (or it was linked already).
  linked,

  /// This version of the app has no Google sign-in (no client ID, a release app).
  unavailable,

  /// It did not work: [LinkResult.message] says why.
  failed,

  /// The user closed the window of Google without choosing: nothing to say.
  cancelled,
}

/// The end of a try to link Google, and its sentence for the user.
@immutable
class LinkResult {
  const LinkResult(this.outcome, [this.message]);

  final LinkOutcome outcome;

  /// A sentence for the user (for every outcome but `cancelled`).
  final String? message;
}

/// The linked accounts of the user who is logged in, for the card *Linked accounts* of Settings, and the
/// action that links Google (subject V.1: *once the user has an account on your platform, the application
/// must allow them to link their network account*).
///
/// A signed-out user has none, and the backend is not asked (Settings is open before the log in).
class LinkedAccountsController extends AsyncNotifier<LinkedAccounts> {
  @override
  Future<LinkedAccounts> build() async {
    final signedIn = ref.watch(
      authControllerProvider.select((session) => session.value != null),
    );
    if (!signedIn) return LinkedAccounts.none;
    return ref.read(authRepositoryProvider).fetchLinkedAccounts();
  }

  /// Links the Google account of the user. The ID token comes from [token] (the button that Google draws
  /// on the web gives it by itself) or, without it, from the window of Google (a phone). [myEmail] is the
  /// email of the user: the dev token (no Google client ID, a backend in `DEBUG`) links the Google account
  /// of that email.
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
          // The Google account is the one of another account of Music Room: the backend keeps it there.
          ? 'This Google account is already linked to another Music Room account.'
          // Google (or the backend) did not accept the token.
          : 'Could not link Google. Try again.';
      return LinkResult(LinkOutcome.failed, message);
    }
  }
}

/// The linked accounts of the user (see [LinkedAccountsController]).
final linkedAccountsProvider =
    AsyncNotifierProvider.autoDispose<LinkedAccountsController, LinkedAccounts>(
      LinkedAccountsController.new,
    );
