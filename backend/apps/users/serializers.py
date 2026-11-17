from rest_framework import serializers
from django.contrib.auth import get_user_model
from core import plans
from .avatars import AvatarAddressField, avatar_address, prepare_avatar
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
            'music_preferences', 'date_joined', 'plan'
        ]
        # `avatar_url` cannot be written (mini phase 8.8): a picture is only an upload (`PUT users/me/avatar/`) or the
        # picture of Google at the first sign-in. Before, any user could write any web address, and the phone of
        # every person who saw them then loaded it: its owner learned their address (IP), and it could even be an
        # address of their home network (a router page). A client that sends it gets a 200 and nothing changes,
        # like for `email`.
        # `plan` is only changed by `POST users/me/plan/` (bonus VI.3), like the picture: a client that sends it in
        # `PATCH users/me/` gets a 200 and nothing changes.
        read_only_fields = ['id', 'email', 'date_joined', 'avatar_url', 'plan']
        extra_kwargs = {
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



class PlanSerializer(serializers.Serializer):
    """The body of `POST users/me/plan/`: the offer to switch to."""
    plan = serializers.ChoiceField(choices=list(plans.PLANS), help_text='`FREE` or `PREMIUM`.')


class AvatarUploadSerializer(serializers.Serializer):
    """The body of `PUT users/me/avatar/`: the file of the new picture."""
    avatar = serializers.FileField(help_text='A JPEG, PNG, WebP or GIF picture, 5 MB at most.')

    def validate_avatar(self, upload):
        return prepare_avatar(upload)

class PremiumMarkMixin(serializers.Serializer):
    """
    The public mark of a Premium account (bonus VI.3): `is_premium`, only a yes or no. The app draws the
    badge *Premium account* and the ring of the primary color around the picture. The name of the offer
    (`plan`) is still only for its owner (`MyProfileSerializer`): nothing about payment or limits is public.
    """
    is_premium = serializers.SerializerMethodField(help_text='`true` when the user is on the Premium offer.')

    def get_is_premium(self, user) -> bool:
        return plans.is_premium(user)


class PublicProfileSerializer(PremiumMarkMixin, serializers.ModelSerializer):
    """Profile visible to strangers (only public bio & music tastes, and whether the account is Premium)."""
    avatar_url = AvatarAddressField()

    class Meta:
        model = User
        fields = ['id', 'display_name', 'avatar_url', 'public_bio', 'music_preferences', 'is_premium']

class FriendProfileSerializer(PremiumMarkMixin, serializers.ModelSerializer):
    """Profile visible to accepted friends (public + friends-only bio)."""
    avatar_url = AvatarAddressField()

    class Meta:
        model = User
        fields = [
            'id', 'display_name', 'avatar_url',
            'public_bio', 'friends_only_bio', 'music_preferences', 'is_premium'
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
