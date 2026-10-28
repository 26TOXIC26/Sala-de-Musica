from django.core.validators import URLValidator
from rest_framework import serializers
from django.contrib.auth import get_user_model
from .models import Friendship

User = get_user_model()

# The limits of a profile (gap G20): before, `PATCH users/me/` took genres of any kind and number,
# a picture address of any scheme (`ftp://`) and texts of any length, and the public profile goes to
# every stranger. The app keeps to them already.
PUBLIC_BIO_MAX = 300  # the counter of the design
OTHER_TEXT_MAX = 1000  # the friends-only bio and the private notes
GENRES_MAX = 20
GENRE_NAME_MAX = 30  # the same as the app (`maxGenreNameLength`)


class MyProfileSerializer(serializers.ModelSerializer):
    """Full profile for the currently authenticated user (includes private notes)."""
    music_preferences = serializers.ListField(
        child=serializers.CharField(max_length=GENRE_NAME_MAX), max_length=GENRES_MAX, required=False,
    )

    class Meta:
        model = User
        fields = [
            'id', 'email', 'display_name', 'avatar_url',
            'public_bio', 'friends_only_bio', 'private_notes',
            'music_preferences', 'date_joined'
        ]
        read_only_fields = ['id', 'email', 'date_joined']
        extra_kwargs = {
            'avatar_url': {'validators': [URLValidator(schemes=['http', 'https'])]},
            'public_bio': {'max_length': PUBLIC_BIO_MAX},
            'friends_only_bio': {'max_length': OTHER_TEXT_MAX},
            'private_notes': {'max_length': OTHER_TEXT_MAX},
        }

class PublicProfileSerializer(serializers.ModelSerializer):
    """Profile visible to strangers (only public bio & music tastes)."""
    class Meta:
        model = User
        fields = ['id', 'display_name', 'avatar_url', 'public_bio', 'music_preferences']

class FriendProfileSerializer(serializers.ModelSerializer):
    """Profile visible to accepted friends (public + friends-only bio)."""
    class Meta:
        model = User
        fields = [
            'id', 'display_name', 'avatar_url',
            'public_bio', 'friends_only_bio', 'music_preferences'
        ]

class FriendshipSerializer(serializers.ModelSerializer):
    sender_name = serializers.CharField(source='sender.display_name', read_only=True)
    sender_avatar = serializers.URLField(source='sender.avatar_url', read_only=True)
    receiver_name = serializers.CharField(source='receiver.display_name', read_only=True)
    receiver_avatar = serializers.URLField(source='receiver.avatar_url', read_only=True)

    class Meta:
        model = Friendship
        fields = [
            'id', 'sender', 'sender_name', 'sender_avatar',
            'receiver', 'receiver_name', 'receiver_avatar',
            'status', 'created_at'
        ]
        read_only_fields = ['sender', 'created_at']
