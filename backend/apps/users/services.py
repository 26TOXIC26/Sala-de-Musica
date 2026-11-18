from django.db.models import Q

from .models import Friendship


def are_friends(user_a, user_b):
    return Friendship.objects.filter(
        Q(sender=user_a, receiver=user_b) | Q(sender=user_b, receiver=user_a), status='ACCEPTED'
    ).exists()
