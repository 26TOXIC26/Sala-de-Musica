from rest_framework import serializers
from .models import Playlist, PlaylistMember, PlaylistTrack

class PlaylistTrackSerializer(serializers.ModelSerializer):
    class Meta:
        model = PlaylistTrack
        fields = [
            'id', 'track_id', 'title', 'artist', 'album_art_url',
            'preview_audio_url', 'duration_sec', 'position',
            'added_by', 'added_at'
        ]

class PlaylistMemberSerializer(serializers.ModelSerializer):
    user_name = serializers.CharField(source='user.display_name', read_only=True)
    user_avatar = serializers.URLField(source='user.avatar_url', read_only=True)

    class Meta:
        model = PlaylistMember
        fields = ['id', 'user', 'user_name', 'user_avatar', 'role', 'joined_at']

class PlaylistSerializer(serializers.ModelSerializer):
    creator_name = serializers.CharField(source='creator.display_name', read_only=True)
    tracks_count = serializers.IntegerField(source='tracks.count', read_only=True)
    tracks = PlaylistTrackSerializer(many=True, read_only=True)

    class Meta:
        model = Playlist
        fields = [
            'id', 'title', 'description', 'creator', 'creator_name',
            'is_public', 'requires_license', 'version', 'tracks_count',
            'tracks', 'created_at', 'updated_at'
        ]
        read_only_fields = ['creator', 'version', 'created_at', 'updated_at']

class AddTrackSerializer(serializers.Serializer):
    track_id = serializers.CharField()
    title = serializers.CharField()
    artist = serializers.CharField()
    album_art_url = serializers.URLField(required=False, allow_blank=True)
    preview_audio_url = serializers.URLField(required=False, allow_blank=True)
    duration_sec = serializers.IntegerField(default=0)

class ReorderTrackSerializer(serializers.Serializer):
    track_id = serializers.UUIDField()
    prev_position = serializers.FloatField(required=False, allow_null=True)
    next_position = serializers.FloatField(required=False, allow_null=True)
    expected_version = serializers.IntegerField(help_text="Current version on client to detect concurrency conflicts")

class InviteMemberSerializer(serializers.Serializer):
    user_id = serializers.UUIDField()
    role = serializers.ChoiceField(choices=['EDITOR', 'VIEWER'], default='EDITOR')
