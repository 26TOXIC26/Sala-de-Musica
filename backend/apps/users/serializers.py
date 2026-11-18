from rest_framework import serializers
from django.contrib.auth import get_user_model
from core import plans
from .avatars import AvatarAddressField, avatar_address, prepare_avatar
from .models import Friendship
from .premium_mark import PremiumMarkField

User = get_user_model()

PUBLIC_BIO_MAX = 300
OTHER_TEXT_MAX = 1000
GENRES_MAX = 20
GENRE_NAME_MAX = 30


class MyProfileSerializer(serializers.ModelSerializer):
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
        read_only_fields = ['id', 'email', 'date_joined', 'avatar_url', 'plan']
        extra_kwargs = {
            'public_bio': {'max_length': PUBLIC_BIO_MAX},
            'friends_only_bio': {'max_length': OTHER_TEXT_MAX},
            'private_notes': {'max_length': OTHER_TEXT_MAX},
        }

    def to_representation(self, user):
        data = super().to_representation(user)
        data['avatar_url'] = avatar_address(user, self.context.get('request'))
        return data


class PlanSerializer(serializers.Serializer):
    plan = serializers.ChoiceField(choices=list(plans.PLANS), help_text='`FREE` or `PREMIUM`.')


class AvatarUploadSerializer(serializers.Serializer):
    avatar = serializers.FileField(help_text='A JPEG, PNG, WebP or GIF picture, 5 MB at most.')

    def validate_avatar(self, upload):
        return prepare_avatar(upload)

class PublicProfileSerializer(serializers.ModelSerializer):
    avatar_url = AvatarAddressField()
    is_premium = PremiumMarkField()

    class Meta:
        model = User
        fields = ['id', 'display_name', 'avatar_url', 'public_bio', 'music_preferences', 'is_premium']

class FriendProfileSerializer(serializers.ModelSerializer):
    avatar_url = AvatarAddressField()
    is_premium = PremiumMarkField()

    class Meta:
        model = User
        fields = [
            'id', 'display_name', 'avatar_url',
            'public_bio', 'friends_only_bio', 'music_preferences', 'is_premium'
        ]

class FriendshipSerializer(serializers.ModelSerializer):
    sender_name = serializers.CharField(source='sender.display_name', read_only=True)
    sender_avatar = AvatarAddressField(source='sender')
    sender_is_premium = PremiumMarkField(source='sender')
    receiver_name = serializers.CharField(source='receiver.display_name', read_only=True)
    receiver_avatar = AvatarAddressField(source='receiver')
    receiver_is_premium = PremiumMarkField(source='receiver')

    class Meta:
        model = Friendship
        fields = [
            'id', 'sender', 'sender_name', 'sender_avatar', 'sender_is_premium',
            'receiver', 'receiver_name', 'receiver_avatar', 'receiver_is_premium',
            'status', 'created_at'
        ]
        read_only_fields = ['sender', 'created_at']
