"""
The two offers of the app, Free and Premium (bonus VI.3, *Free subscription vs. Paid subscription*).

Every user has one offer (`User.plan`) and switches between the two with `POST users/me/plan/`.
There is **no payment**: the switch is a test shop, so the evaluator can try both offers.

**What Premium adds** (one functionality of the Playlist Editor; the rest is the same for both):

| | Free | Premium |
|---|---|---|
| Listen, vote, suggest songs, host rooms | yes | yes |
| Make playlists, add / remove / move songs | yes | yes |
| Share a playlist with a friend as a **viewer** | yes | yes |
| **Choose who can edit** a playlist of yours: turn on *Only invited people can edit* (the license) and make a friend an **editor** | no | yes |

The rule is checked here, in the backend, not only in the app: a call that a Free user may not make is a
**403** `{"error": "<a sentence>", "code": "premium_required"}`. The app reads the code and offers the
switch. Nothing is taken away when a user goes back to Free: the playlists, the editors and the license that
exist stay as they are; Free only stops the user from **adding** new ones.
"""
from rest_framework.exceptions import PermissionDenied

FREE = 'FREE'
PREMIUM = 'PREMIUM'
PLANS = (FREE, PREMIUM)

#: The `code` of the answer of a call that only a Premium user may make.
PREMIUM_REQUIRED = 'premium_required'

#: The sentences of the two things that are Premium only (the app shows them as they are).
LICENSE_NEEDS_PREMIUM = 'Only Premium members can limit editing to invited people.'
EDITOR_NEEDS_PREMIUM = 'Only Premium members can make a friend an editor. A viewer can be added on the Free plan.'


def is_premium(user):
    """Is [user] on the Premium offer?"""
    return getattr(user, 'plan', FREE) == PREMIUM


class PremiumRequired(PermissionDenied):
    """
    A 403 for a call that needs Premium. It carries the same `{"error": ...}` as the other refusals of
    the playlists, and the `code` that tells the app to offer the switch.
    """

    def __init__(self, message):
        super().__init__(detail={'error': message, 'code': PREMIUM_REQUIRED})


def require_premium(user, message):
    """Stops the call with a [PremiumRequired] unless [user] is on Premium."""
    if not is_premium(user):
        raise PremiumRequired(message)
