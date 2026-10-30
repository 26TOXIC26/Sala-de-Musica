"""
What happens to the photo of a user when the account is deleted (mini phase 8.8).

A file is not deleted with its row: without this, the photo of a deleted account would stay in the folder, and
anybody who had its address could still load it.
"""
from django.contrib.auth import get_user_model
from django.db import transaction
from django.db.models.signals import post_delete

from .avatars import delete_avatar_file


def delete_the_photo_with_the_user(sender, instance, **kwargs):
    """Deletes the file of the photo of [instance], once the deletion of the user is saved (if the deletion is undone,
    the user keeps their photo)."""
    name = instance.avatar.name if instance.avatar else None
    if name:
        transaction.on_commit(lambda: delete_avatar_file(name))


def connect():
    post_delete.connect(delete_the_photo_with_the_user, sender=get_user_model(), dispatch_uid='users-delete-photo')
