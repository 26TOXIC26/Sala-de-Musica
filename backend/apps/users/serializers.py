from rest_framework import serializers
from django.contrib.auth import get_user_model
from .models import Friendship

User = get_user_model()

class MyProfileSerializer(serializers.ModelSerializer):
    """Full profile for the currently authenticated user (includes private notes)."""
    class Meta:
        model = User
        fields = [
            'id', 'email', 'display_name', 'avatar_url',
            'public_bio', 'friends_only_bio', 'private_notes',
            'music_preferences', 'date_joined'
        ]
        read_only_fields = ['id', 'email', 'date_joined']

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
