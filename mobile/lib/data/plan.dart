/// The two offers of the app (bonus VI.3, *Free subscription vs. Paid subscription*).
///
/// A user is on one of them and switches in Settings (`POST users/me/plan/`); there is **no
/// payment**, so both can be tried. What each one gives:
///
/// - [free]: listen, vote, make playlists, add, remove and move songs, share a playlist with a friend
///   as a *viewer*.
/// - [premium]: all of that, and **choosing who can edit** a playlist: the switch *Only invited people
///   can edit* and the role *Editor*.
///
/// The backend decides (`core/plans.py`): a call that a Free user may not make is a 403 with the code
/// `premium_required` (see `ApiException.premiumRequired`). The app only offers the switch.
enum Plan {
  free('FREE', 'Free'),
  premium('PREMIUM', 'Premium');

  const Plan(this.apiName, this.label);

  /// The name in the API (`FREE`, `PREMIUM`).
  final String apiName;

  /// The name for the user.
  final String label;

  /// The plan that the backend named, or `null` for a name that is not one (an older backend has
  /// no plan at all).
  static Plan? fromApi(Object? value) {
    for (final plan in values) {
      if (plan.apiName == value) return plan;
    }
    return null;
  }
}
