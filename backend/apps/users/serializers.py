from django.core.validators import URLValidator
from rest_framework import serializers
from django.contrib.auth import get_user_model
from .avatars import AvatarAddressField, avatar_address, delete_avatar_file, prepare_avatar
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

    def to_representation(self, user):
        data = super().to_representation(user)
        # The picture of the user: the uploaded one (its address follows the host of the caller), or the
        # web address (mini phase 8.1).
        data['avatar_url'] = avatar_address(user, self.context.get('request'))
        return data

    def to_internal_value(self, data):
        user = self.instance
        if user is not None and user.avatar and data.get('avatar_url') == avatar_address(user, self.context.get('request')):
            # A client that sends back the whole profile sends the address of the upload: it is not a change
            # (and it is not checked: a host like `backend` or `testserver` is not a "valid URL").
            data = data.copy()
            data.pop('avatar_url')
        return super().to_internal_value(data)

    def update(self, user, validated_data):
        if 'avatar_url' in validated_data and user.avatar:
            # A web address (or `null`) replaces the uploaded picture.
            old = user.avatar.name
            user.avatar = None
            user = super().update(user, validated_data)
            delete_avatar_file(old)
            return user
        return super().update(user, validated_data)


class AvatarUploadSerializer(serializers.Serializer):
    """The body of `PUT users/me/avatar/`: the file of the new picture."""
    avatar = serializers.FileField(help_text='A JPEG, PNG, WebP or GIF picture, 5 MB at most.')

    def validate_avatar(self, upload):
        return prepare_avatar(upload)

class PublicProfileSerializer(serializers.ModelSerializer):
    """Profile visible to strangers (only public bio & music tastes)."""
    avatar_url = AvatarAddressField()

    class Meta:
        model = User
        fields = ['id', 'display_name', 'avatar_url', 'public_bio', 'music_preferences']

class FriendProfileSerializer(serializers.ModelSerializer):
    """Profile visible to accepted friends (public + friends-only bio)."""
    avatar_url = AvatarAddressField()

    class Meta:
        model = User
        fields = [
            'id', 'display_name', 'avatar_url',
            'public_bio', 'friends_only_bio', 'music_preferences'
        ]

class FriendshipSerializer(serializers.ModelSerializer):
    sender_name = serializers.CharField(source='sender.display_name', read_only=True)
    sender_avatar = AvatarAddressField(source='sender')
    receiver_name = serializers.CharField(source='receiver.display_name', read_only=True)
    receiver_avatar = AvatarAddressField(source='receiver')

    class Meta:
        model = Friendship
        fields = [
            'id', 'sender', 'sender_name', 'sender_avatar',
            'receiver', 'receiver_name', 'receiver_avatar',
            'status', 'created_at'
        ]
        read_only_fields = ['sender', 'created_at']
