from django.db.models import Q

from .models import Friendship


def are_friends(user_a, user_b):
    """True when [user_a] and [user_b] are friends: an accepted request, in either direction."""
    return Friendship.objects.filter(
        Q(sender=user_a, receiver=user_b) | Q(sender=user_b, receiver=user_a), status='ACCEPTED'
    ).exists()
