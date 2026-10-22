/// The user closed the window of Google (or Facebook) without choosing an
/// account.
///
/// It is not an error, so nothing is said to the user: the page only stops its
/// spinner. A token source throws it when that happens.
class SocialSignInCancelled implements Exception {
  const SocialSignInCancelled();

  @override
  String toString() => 'SocialSignInCancelled';
}
