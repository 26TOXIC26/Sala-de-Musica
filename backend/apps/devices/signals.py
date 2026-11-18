from django.db.models.signals import post_delete, post_save
from django.dispatch import receiver

from apps.users.models import Friendship
from .services import end_delegations_unless_friends


@receiver([post_save, post_delete], sender=Friendship)
def friendship_changed(sender, instance, **kwargs):
    end_delegations_unless_friends(instance.sender_id, instance.receiver_id)
