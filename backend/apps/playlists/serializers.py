from drf_spectacular.utils import extend_schema_field
from rest_framework import serializers
from apps.users.avatars import AvatarAddressField
from apps.users.premium_mark import PremiumMarkField
from .models import Playlist, PlaylistMember, PlaylistTrack
from .services import playlist_roles

class PlaylistTrackSerializer(serializers.ModelSerializer):
    added_by_name = serializers.SerializerMethodField()

    class Meta:
        model = PlaylistTrack
        fields = [
            'id', 'track_id', 'title', 'artist', 'album_art_url',
            'preview_audio_url', 'duration_sec', 'position',
            'added_by', 'added_by_name', 'added_at'
        ]

    @extend_schema_field({'type': 'string', 'nullable': True})
    def get_added_by_name(self, track):
        """The name of the person who added the song, or null when their account is gone (gap G10).
        The places that list tracks use `select_related('added_by')`, so this is no query per track."""
        return track.added_by.display_name if track.added_by_id else None

class PlaylistMemberSerializer(serializers.ModelSerializer):
    user_name = serializers.CharField(source='user.display_name', read_only=True)
    user_avatar = AvatarAddressField(source='user')
    user_is_premium = PremiumMarkField(source='user')

    class Meta:
        model = PlaylistMember
        fields = ['id', 'user', 'user_name', 'user_avatar', 'user_is_premium', 'role', 'joined_at']

class PlaylistSerializer(serializers.ModelSerializer):
    creator_name = serializers.CharField(source='creator.display_name', read_only=True)
    creator_avatar = AvatarAddressField(source='creator')
    creator_is_premium = PremiumMarkField(source='creator')
    tracks_count = serializers.IntegerField(source='tracks.count', read_only=True)
    tracks = PlaylistTrackSerializer(many=True, read_only=True)
    my_role = serializers.SerializerMethodField()
    members_count = serializers.SerializerMethodField()

    class Meta:
        model = Playlist
        fields = [
            'id', 'title', 'description', 'creator', 'creator_name', 'creator_avatar', 'creator_is_premium',
            'is_public', 'requires_license', 'version', 'tracks_count',
            'my_role', 'members_count',
            'tracks', 'created_at', 'updated_at'
        ]
        read_only_fields = ['creator', 'version', 'created_at', 'updated_at']

    def _roles(self, playlist):
        # One query for both fields of one playlist.
        if not hasattr(playlist, '_roles_cache'):
            playlist._roles_cache = playlist_roles(playlist)
        return playlist._roles_cache

    @extend_schema_field({'type': 'string', 'enum': ['OWNER', 'EDITOR', 'VIEWER'], 'nullable': True})
    def get_my_role(self, playlist):
        """The role of the user who asks: OWNER, EDITOR, VIEWER, or null (not a member: a public playlist that they only see)."""
        request = self.context.get('request')
        if request is None or not request.user.is_authenticated:
            return None
        return self._roles(playlist).get(request.user.id)

    @extend_schema_field(serializers.IntegerField())
    def get_members_count(self, playlist):
        """How many people are in the playlist, the owner included."""
        return len(self._roles(playlist))

class AddTrackSerializer(serializers.Serializer):
    # The limits are the ones of the columns of `PlaylistTrack` (gap G24): a longer text
    # must be a 400 with a sentence, not a 500 from the database.
    track_id = serializers.CharField(max_length=100)
    title = serializers.CharField(max_length=255)
    artist = serializers.CharField(max_length=255)
    album_art_url = serializers.URLField(required=False, allow_blank=True, max_length=1000)
    preview_audio_url = serializers.URLField(required=False, allow_blank=True, max_length=1000)
    duration_sec = serializers.IntegerField(default=0)

class ReorderTrackSerializer(serializers.Serializer):
    track_id = serializers.UUIDField()
    prev_position = serializers.FloatField(required=False, allow_null=True)
    next_position = serializers.FloatField(required=False, allow_null=True)
    expected_version = serializers.IntegerField(help_text="Current version on client to detect concurrency conflicts")

class InviteMemberSerializer(serializers.Serializer):
    user_id = serializers.UUIDField()
    role = serializers.ChoiceField(choices=['EDITOR', 'VIEWER'], default='EDITOR')

class ChangeRoleSerializer(serializers.Serializer):
    # OWNER is not a role that can be given: the owner is the creator.
    role = serializers.ChoiceField(choices=['EDITOR', 'VIEWER'])
