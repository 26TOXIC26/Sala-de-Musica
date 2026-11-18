from django.contrib.auth import get_user_model
from django.db import transaction
from django.db.models.signals import post_delete

from .avatars import delete_avatar_file


def delete_the_photo_with_the_user(sender, instance, **kwargs):
    name = instance.avatar.name if instance.avatar else None
    if name:
        transaction.on_commit(lambda: delete_avatar_file(name))


def connect():
    post_delete.connect(delete_the_photo_with_the_user, sender=get_user_model(), dispatch_uid='users-delete-photo')
