import uuid
from datetime import timedelta

from django.conf import settings
from django.db import models
from django.utils import timezone

# A device is online while its player socket is open and it was heard in this time (the
# app pings every 20 seconds). A socket that was never closed (a backend that stopped)
# does not keep a device online for ever.
ONLINE_WINDOW = timedelta(seconds=70)


class Device(models.Model):
    """
    One copy of the app where a user is logged in: a phone, a tablet, a browser
    (mini phase 7.2, plan.md 5.11). The device plays the music itself; its owner can
    give the control of it to friends (`DeviceDelegation`).
    """
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    owner = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name='devices')
    # The random id that the app made at its first start and keeps on the device.
    client_id = models.CharField(max_length=64)
    name = models.CharField(max_length=100, help_text="e.g. Pixel 8, Chrome on Linux")
    platform = models.CharField(max_length=20, blank=True, default='')
    app_version = models.CharField(max_length=20, blank=True, default='')
    # What the device plays, as the device itself said it: `{"track": {...} or null,
    # "playing": true or false}`.
    now_playing = models.JSONField(null=True, blank=True)
    # How many player sockets of the device are open now, and when it was last heard.
    player_connections = models.PositiveIntegerField(default=0)
    last_seen = models.DateTimeField(null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        unique_together = ('owner', 'client_id')
        ordering = ['created_at']

    @property
    def is_online(self):
        return (self.player_connections > 0 and self.last_seen is not None
                and timezone.now() - self.last_seen <= ONLINE_WINDOW)

    def __str__(self):
        return f"{self.name} ({self.owner.display_name})"


class DeviceDelegation(models.Model):
    """
    The license of one device for one friend: what the friend may do with the music of
    the device. The owner can always do everything.
    """
    PLAYBACK = 'PLAYBACK'
    SONGS = 'SONGS'
    FULL = 'FULL'
    SCOPE_CHOICES = [
        (PLAYBACK, 'Play and pause'),
        (SONGS, 'Choose the song'),
        (FULL, 'Full control'),
    ]

    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    device = models.ForeignKey(Device, on_delete=models.CASCADE, related_name='delegations')
    user = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name='device_delegations')
    scope = models.CharField(max_length=10, choices=SCOPE_CHOICES)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        unique_together = ('device', 'user')
        ordering = ['created_at']

    def __str__(self):
        return f"{self.device.name} -> {self.user.display_name} ({self.scope})"
