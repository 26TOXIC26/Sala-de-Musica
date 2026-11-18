from urllib.parse import urlparse

from django.contrib.auth import get_user_model
from rest_framework import serializers

from apps.users.avatars import AvatarAddressField
from apps.users.premium_mark import PremiumMarkField
from .models import Device, DeviceDelegation

User = get_user_model()

# The addresses of a song must be the ones of Deezer (the search of apps/music gives
# them): a friend who chooses the song makes the phone of the owner load them.
DEEZER_HOSTS = ('dzcdn.net', 'deezer.com')


def deezer_address(value):
    if not value:
        return
    address = urlparse(value)
    host = (address.hostname or '').lower()
    if address.scheme != 'https' or not any(host == name or host.endswith('.' + name) for name in DEEZER_HOSTS):
        raise serializers.ValidationError('Only an address of Deezer is allowed.')


class TrackSerializer(serializers.Serializer):
    """A song with its preview, with the names of a suggestion in a room (apps/events)."""
    track_id = serializers.CharField(max_length=100)
    title = serializers.CharField(max_length=255)
    artist = serializers.CharField(max_length=255)
    album_art_url = serializers.URLField(required=False, allow_blank=True, max_length=1000, validators=[deezer_address])
    preview_audio_url = serializers.URLField(max_length=1000, validators=[deezer_address])
    duration_sec = serializers.IntegerField(min_value=0, default=0)


class NowPlayingSerializer(serializers.Serializer):
    """What a device plays, as its player socket sends it."""
    track = TrackSerializer(allow_null=True)
    playing = serializers.BooleanField()


class PersonSerializer(serializers.ModelSerializer):
    avatar_url = AvatarAddressField()
    is_premium = PremiumMarkField()

    class Meta:
        model = User
        fields = ['id', 'display_name', 'avatar_url', 'is_premium']


class DelegationSerializer(serializers.ModelSerializer):
    """A friend who controls a device of mine, and how (only sent, never read)."""
    user = PersonSerializer()

    class Meta:
        model = DeviceDelegation
        fields = ['user', 'scope', 'created_at', 'updated_at']


class DeviceSerializer(serializers.ModelSerializer):
    """A device of mine, with the friends who control it (only sent, never read)."""
    is_online = serializers.BooleanField()
    delegations = DelegationSerializer(many=True)

    class Meta:
        model = Device
        fields = ['id', 'client_id', 'name', 'platform', 'app_version', 'is_online', 'last_seen',
                  'now_playing', 'delegations', 'created_at', 'updated_at']
        read_only_fields = fields


class RegisterDeviceSerializer(serializers.Serializer):
    client_id = serializers.RegexField(r'^[A-Za-z0-9_-]{8,64}$',
                                       help_text='The random id that the app keeps on the device (8 to 64 letters, digits, - or _).')
    name = serializers.CharField(max_length=100, help_text='e.g. Pixel 8, Chrome on Linux')
    platform = serializers.CharField(max_length=20, required=False, allow_blank=True, default='')
    app_version = serializers.CharField(max_length=20, required=False, allow_blank=True, default='')


class SharedDeviceSerializer(serializers.ModelSerializer):
    """
    A device that a friend gave me (read from my delegation): its owner and my scope.
    Only sent, never read.
    """
    id = serializers.UUIDField(source='device.id')
    name = serializers.CharField(source='device.name')
    platform = serializers.CharField(source='device.platform')
    is_online = serializers.BooleanField(source='device.is_online')
    last_seen = serializers.DateTimeField(source='device.last_seen')
    now_playing = serializers.JSONField(source='device.now_playing')
    owner = PersonSerializer(source='device.owner')

    class Meta:
        model = DeviceDelegation
        fields = ['id', 'name', 'platform', 'is_online', 'last_seen', 'now_playing', 'owner', 'scope', 'created_at']


class DelegateSerializer(serializers.Serializer):
    user_id = serializers.UUIDField(help_text='An accepted friend.')
    scope = serializers.ChoiceField(choices=DeviceDelegation.SCOPE_CHOICES)


class CommandSerializer(serializers.Serializer):
    action = serializers.ChoiceField(choices=['play', 'pause', 'play_track'])
    track = TrackSerializer(required=False, help_text='Only for play_track.')

    def validate(self, data):
        if data['action'] == 'play_track' and not data.get('track'):
            raise serializers.ValidationError({'track': 'play_track needs a song.'})
        return data
