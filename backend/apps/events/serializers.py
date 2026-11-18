import json
import re
import sys
import time
import urllib.request
from django.conf import settings
from drf_spectacular.utils import extend_schema_field
from rest_framework import serializers
from apps.users.avatars import AvatarAddressField
from apps.users.premium_mark import PremiumMarkField
from .models import EventRoom, EventTrack, TrackVote, EventInvite

class EventTrackSerializer(serializers.ModelSerializer):
    my_vote = serializers.SerializerMethodField()
    added_by_name = serializers.SerializerMethodField()
    preview_audio_url = serializers.SerializerMethodField()

    class Meta:
        model = EventTrack
        fields = [
            'id', 'track_id', 'title', 'artist', 'album_art_url',
            'duration_sec', 'preview_audio_url', 'score',
            'added_by', 'added_by_name', 'added_at', 'my_vote'
        ]

    @extend_schema_field({'type': 'string', 'nullable': True})
    def get_preview_audio_url(self, track):
        url = track.preview_audio_url
        if 'test' in sys.argv or getattr(settings, 'TESTING', False):
            return url
        if not url:
            fresh = self._fetch_fresh_preview(track)
            return fresh or url
        m = re.search(r'exp=(\d+)', url)
        if m and int(m.group(1)) <= time.time() + 300:
            fresh = self._fetch_fresh_preview(track)
            return fresh or url
        return url

    @classmethod
    def _fetch_fresh_preview(cls, track):
        track_id = str(track.track_id or '').strip()
        if not track_id or not track_id.isdigit():
            return None
        try:
            req = urllib.request.Request(f'https://api.deezer.com/track/{track_id}', headers={'User-Agent': 'Mozilla/5.0'})
            with urllib.request.urlopen(req, timeout=3) as resp:
                data = json.loads(resp.read().decode())
                preview = data.get('preview')
                if preview:
                    track.preview_audio_url = preview
                    track.save(update_fields=['preview_audio_url'])
                    return preview
        except Exception:
            pass
        return None

    @extend_schema_field({'type': 'string', 'nullable': True})
    def get_added_by_name(self, track):
        """The name of the person who suggested the song, or null when their account is gone (gap G10).
        The places that list tracks use `select_related('added_by')`, so this is no query per track."""
        return track.added_by.display_name if track.added_by_id else None

    def get_my_vote(self, obj) -> int:
        request = self.context.get('request')
        if request and request.user.is_authenticated:
            vote = TrackVote.objects.filter(event_track=obj, user=request.user).first()
            return vote.value if vote else 0
        return 0

class EventRoomSerializer(serializers.ModelSerializer):
    creator_name = serializers.CharField(source='creator.display_name', read_only=True)
    creator_avatar = AvatarAddressField(source='creator')
    creator_is_premium = PremiumMarkField(source='creator')
    tracks_count = serializers.IntegerField(source='tracks.count', read_only=True)
    is_invited = serializers.SerializerMethodField()
    is_accepted = serializers.SerializerMethodField()
    can_vote = serializers.SerializerMethodField()

    class Meta:
        model = EventRoom
        fields = [
            'id', 'title', 'description', 'creator', 'creator_name', 'creator_avatar', 'creator_is_premium',
            'is_public', 'requires_invite_license', 'requires_geo_time_license',
            'geo_latitude', 'geo_longitude', 'geo_radius_meters',
            'time_window_start', 'time_window_end', 'tracks_count',
            'created_at', 'is_invited', 'is_accepted', 'can_vote'
        ]
        read_only_fields = ['creator', 'created_at']

    def get_is_invited(self, obj) -> bool:
        request = self.context.get('request')
        if request and request.user.is_authenticated:
            return EventInvite.objects.filter(event=obj, user=request.user).exists()
        return False

    def get_is_accepted(self, obj) -> bool:
        request = self.context.get('request')
        if request and request.user.is_authenticated:
            return EventInvite.objects.filter(event=obj, user=request.user, is_accepted=True).exists()
        return False

    def get_can_vote(self, obj) -> bool:
        request = self.context.get('request')
        if request and request.user.is_authenticated:
            is_creator = (obj.creator_id == request.user.id)
            if is_creator:
                return True
            is_accepted = EventInvite.objects.filter(event=obj, user=request.user, is_accepted=True).exists()
            if not obj.is_public and not is_accepted:
                return False
            if obj.requires_invite_license and not is_accepted:
                return False
            return True
        return False

class PlaybackAnswerSerializer(serializers.Serializer):
    """
    What plays in a room, on the clock of the server (see `apps/events/playback.py`). The same message
    comes by `GET events/{event_id}/playback/` and by the WebSocket of the room (`type` is `PLAYBACK`).
    All the times are in milliseconds since 1970, on the clock of the **server**: a phone plays the song
    from `position_ms` and takes `server_time` as the moment of the answer, so the small difference between
    its clock and the one of the server does not matter.
    """
    type = serializers.CharField(help_text='Always `PLAYBACK`.')
    status = serializers.ChoiceField(
        choices=['LIVE', 'UPCOMING', 'ENDED'],
        help_text='`UPCOMING`: the room did not start. `LIVE`: it plays (or waits for its first song). `ENDED`: its time is over.',
    )
    server_time = serializers.IntegerField(help_text='The moment of this answer, on the clock of the server.')
    window_start = serializers.DateTimeField(allow_null=True, help_text='The start of the room, or null.')
    window_end = serializers.DateTimeField(allow_null=True, help_text='The end of the room, or null.')
    track = EventTrackSerializer(allow_null=True, help_text='The song that plays now, or null when nothing plays.')
    started_at = serializers.IntegerField(allow_null=True, help_text='When that song started.')
    position_ms = serializers.IntegerField(allow_null=True, help_text='How far the song is at `server_time`.')
    length_ms = serializers.IntegerField(help_text='How long each song plays (30 seconds, a preview).')
    ends_at = serializers.IntegerField(allow_null=True, help_text='When that song ends (or the room, if it comes first).')
    next_change_at = serializers.IntegerField(
        allow_null=True, help_text='When this answer will not be true any more: ask again, or wait for the next message.',
    )
    cycle = serializers.IntegerField(help_text='How many times the whole list was played from the top before this song.')


class SuggestTrackSerializer(serializers.Serializer):
    # The limits are the ones of the columns of `EventTrack`: a longer text must be a 400
    # with a sentence, not a 500 from the database.
    track_id = serializers.CharField(max_length=100)
    title = serializers.CharField(max_length=255)
    artist = serializers.CharField(max_length=255)
    album_art_url = serializers.URLField(required=False, allow_blank=True, max_length=1000)
    preview_audio_url = serializers.URLField(required=False, allow_blank=True, max_length=1000)
    duration_sec = serializers.IntegerField(default=0)

class VotePayloadSerializer(serializers.Serializer):
    value = serializers.ChoiceField(choices=[(1, 1), (-1, -1)])
    latitude = serializers.FloatField(required=False, allow_null=True)
    longitude = serializers.FloatField(required=False, allow_null=True)

class InviteUserSerializer(serializers.Serializer):
    user_id = serializers.UUIDField()
