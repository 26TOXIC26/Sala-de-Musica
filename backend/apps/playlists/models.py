import uuid
from django.db import models
from django.conf import settings

class Playlist(models.Model):
    """
    Mandatory Service 2: Collaborative Multi-User Playlist Editor.
    Supports real-time editing, Public/Private visibility, and versioned concurrency control.
    """
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    title = models.CharField(max_length=200)
    description = models.TextField(blank=True, null=True)
    creator = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name='created_playlists')
    is_public = models.BooleanField(default=True, help_text="Public playlists can be viewed by all")
    requires_license = models.BooleanField(
        default=False,
        help_text="With this license, only invited members can edit the playlist"
    )
    # Optimistic Concurrency Control counter
    version = models.IntegerField(default=1, db_index=True)

    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    def __str__(self):
        return f"{self.title} (v{self.version})"

class PlaylistMember(models.Model):
    ROLE_CHOICES = [
        ('OWNER', 'Owner'),
        ('EDITOR', 'Editor'),
        ('VIEWER', 'Viewer'),
    ]

    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    playlist = models.ForeignKey(Playlist, on_delete=models.CASCADE, related_name='members')
    user = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name='playlist_memberships')
    role = models.CharField(max_length=20, choices=ROLE_CHOICES, default='EDITOR')
    joined_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        unique_together = ('playlist', 'user')

class PlaylistTrack(models.Model):
    """
    Track inside playlist ordered by fractional 'position'.
    Fractional indexing enables fast drag-and-drop reordering without bulk updates.
    """
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    playlist = models.ForeignKey(Playlist, on_delete=models.CASCADE, related_name='tracks')
    track_id = models.CharField(max_length=100)
    title = models.CharField(max_length=255)
    artist = models.CharField(max_length=255)
    # A Deezer preview address is about 270 characters long (it carries a stamp that ends,
    # `?hdnea=exp=...~hmac=...`), so the Django default of 200 made every real song a 500
    # error (gap G24, the same as in `events`).
    album_art_url = models.URLField(max_length=1000, blank=True, null=True)
    preview_audio_url = models.URLField(max_length=1000, blank=True, null=True)
    duration_sec = models.IntegerField(default=0)
    
    # Fractional position (e.g. 1000.0, 1500.0, 2000.0)
    position = models.FloatField(db_index=True)
    
    added_by = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.SET_NULL, null=True)
    added_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['position']

    def __str__(self):
        return f"{self.position}: {self.title} - {self.artist}"
