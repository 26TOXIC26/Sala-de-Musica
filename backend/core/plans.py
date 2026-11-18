from rest_framework.exceptions import PermissionDenied

FREE = 'FREE'
PREMIUM = 'PREMIUM'
PLANS = (FREE, PREMIUM)

PREMIUM_REQUIRED = 'premium_required'

LICENSE_NEEDS_PREMIUM = 'Only Premium members can limit editing to invited people.'
EDITOR_NEEDS_PREMIUM = 'Only Premium members can make a friend an editor. A viewer can be added on the Free plan.'


def is_premium(user):
    return getattr(user, 'plan', FREE) == PREMIUM


class PremiumRequired(PermissionDenied):
    def __init__(self, message):
        super().__init__(detail={'error': message, 'code': PREMIUM_REQUIRED})


def require_premium(user, message):
    if not is_premium(user):
        raise PremiumRequired(message)
