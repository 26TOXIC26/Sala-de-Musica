import uuid
from django.db import models
from django.conf import settings

class EventRoom(models.Model):
    """
    Mandatory Service 1: Music Track Vote Room.
    Supports Public/Private events, invite licenses, and Geo-fencing + Time window licenses.
    """
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    title = models.CharField(max_length=200)
    description = models.TextField(blank=True, null=True)
    creator = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name='created_events')
    is_public = models.BooleanField(default=True, help_text="Public events can be discovered and voted on by anyone")

    # Licensing options (Chapter V.2.1)
    requires_invite_license = models.BooleanField(
        default=False,
        help_text="With this license, only invited users can vote"
    )
    requires_geo_time_license = models.BooleanField(
        default=False,
        help_text="With this license, only users located in venue during specific time can vote"
    )

    geo_latitude = models.FloatField(null=True, blank=True, help_text="Venue latitude")
    geo_longitude = models.FloatField(null=True, blank=True, help_text="Venue longitude")
    geo_radius_meters = models.FloatField(null=True, blank=True, default=200.0, help_text="Allowed radius in meters")
    
    time_window_start = models.DateTimeField(null=True, blank=True)
    time_window_end = models.DateTimeField(null=True, blank=True)

    # The clock of the room (`apps/events/playback.py`): everybody in the room hears the same song at the
    # same moment. The backend keeps which song plays (`playback_track`), since when
    # (`playback_started_at`, on the clock of the server) and how many times the list was played from the
    # top (`playback_cycle`). Nothing here is written by a user: the clock moves it.
    playback_track = models.ForeignKey(
        'EventTrack', on_delete=models.SET_NULL, null=True, blank=True, related_name='+',
        help_text="The song that plays now in the room (kept by the clock of the room)",
    )
    playback_started_at = models.DateTimeField(
        null=True, blank=True, help_text="When the song that plays now started, on the clock of the server",
    )
    playback_cycle = models.PositiveIntegerField(
        default=0, help_text="How many times the whole list was played already (it starts again from the top)",
    )

    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    def __str__(self):
        return f"{self.title} ({'Public' if self.is_public else 'Private'})"

class EventInvite(models.Model):
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    event = models.ForeignKey(EventRoom, on_delete=models.CASCADE, related_name='invitations')
    user = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name='event_invites')
    is_accepted = models.BooleanField(default=False)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        unique_together = ('event', 'user')

class EventTrack(models.Model):
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    event = models.ForeignKey(EventRoom, on_delete=models.CASCADE, related_name='tracks')
    track_id = models.CharField(max_length=100, help_text="Deezer / Spotify Track ID")
    title = models.CharField(max_length=255)
    artist = models.CharField(max_length=255)
    # A Deezer preview address is about 270 characters long (it carries a stamp that ends,
    # `?hdnea=exp=...~hmac=...`), so the Django default of 200 made every real song a 500 error.
    album_art_url = models.URLField(max_length=1000, blank=True, null=True)
    preview_audio_url = models.URLField(max_length=1000, blank=True, null=True)
    duration_sec = models.IntegerField(default=0)
    
    # Voting score (sum of upvotes/downvotes)
    score = models.IntegerField(default=0, db_index=True)

    # The last turn of the list (`EventRoom.playback_cycle`) in which the room played this song: a song is
    # played once in each turn, then the list starts again. -1: never played.
    last_played_cycle = models.IntegerField(default=-1)
    
    added_by = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.SET_NULL, null=True)
    added_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        # Highest score first, then earliest added
        ordering = ['-score', 'added_at']

    def __str__(self):
        return f"{self.title} - {self.artist} (Score: {self.score})"

class TrackVote(models.Model):
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    event_track = models.ForeignKey(EventTrack, on_delete=models.CASCADE, related_name='votes')
    user = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name='track_votes')
    value = models.SmallIntegerField(choices=[(1, 'Upvote'), (-1, 'Downvote')])
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        # Strict unique constraint: a user can only have ONE active vote on a track
        unique_together = ('event_track', 'user')
