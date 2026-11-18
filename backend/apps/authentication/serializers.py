from rest_framework import serializers
from django.contrib.auth import authenticate
from drf_spectacular.utils import extend_schema_field
from apps.users.avatars import AvatarAddressField
from .models import User

class RegisterSerializer(serializers.ModelSerializer):
    password = serializers.CharField(write_only=True, min_length=8)

    class Meta:
        model = User
        fields = ['id', 'email', 'password', 'display_name']

    def create(self, validated_data):
        user = User.objects.create_user(
            email=validated_data['email'],
            password=validated_data['password'],
            display_name=validated_data['display_name'],
            is_email_verified=False
        )
        return user

    def validate_email(self, value):
        # The same person whatever the capital letters (gap G18): an email that only differs by them
        # is taken (the sentence of Django, which the app knows). `create_user` keeps it in lower case.
        if User.objects.filter(email__iexact=value).exists():
            raise serializers.ValidationError('user with this email already exists.')
        return value

class LoginSerializer(serializers.Serializer):
    email = serializers.EmailField()
    password = serializers.CharField(write_only=True)

class VerifyEmailSerializer(serializers.Serializer):
    token = serializers.CharField()

class VerificationStatusSerializer(serializers.Serializer):
    wait_token = serializers.CharField(help_text="The secret that Register (or Log in) gave to this app")

class ForgotPasswordSerializer(serializers.Serializer):
    email = serializers.EmailField()

class ResetPasswordSerializer(serializers.Serializer):
    token = serializers.CharField()
    new_password = serializers.CharField(min_length=8)

class SocialAuthSerializer(serializers.Serializer):
    provider = serializers.ChoiceField(choices=['google', 'facebook'])
    token = serializers.CharField(help_text="Google ID token or Facebook access token")

class LinkedAccountSerializer(serializers.Serializer):
    """One social account that is linked to the user."""
    provider = serializers.CharField(help_text='`google` (or `facebook`).')
    email = serializers.EmailField(allow_null=True, help_text='The email of that account, or null when it is not known.')


class UserSummarySerializer(serializers.ModelSerializer):
    # The social accounts that are linked to this user, for example ['google']: every
    # provider once, in alphabetical order. The Settings page of the phone reads it to
    # show "Linked" (gap G16 in plan.md). The same field is in every answer that
    # carries the user (register, verify-email, login, social, me), so a phone can
    # read the new list right after it links an account.
    linked_providers = serializers.SerializerMethodField()
    # The same accounts one by one, with their own email (the Settings page writes it under *Linked*), the
    # oldest first.
    linked_accounts = serializers.SerializerMethodField()
    avatar_url = AvatarAddressField()

    class Meta:
        model = User
        fields = ['id', 'email', 'display_name', 'avatar_url', 'is_email_verified', 'linked_providers',
                  'linked_accounts']

    def _linked(self, user):
        """The social accounts of [user] (provider, email), the oldest first: one query for both fields."""
        rows = getattr(self, '_linked_rows', None)
        if rows is None:
            rows = self._linked_rows = {}
        if user.pk not in rows:
            rows[user.pk] = list(user.social_accounts.order_by('created_at').values_list('provider', 'email'))
        return rows[user.pk]

    def get_linked_providers(self, user) -> list[str]:
        return sorted({provider for provider, _ in self._linked(user)})

    @extend_schema_field(LinkedAccountSerializer(many=True))
    def get_linked_accounts(self, user):
        return [{'provider': provider, 'email': email or None} for provider, email in self._linked(user)]

class LogoutSerializer(serializers.Serializer):
    refresh = serializers.CharField(help_text="The refresh token to be invalidated")

class ResendVerificationSerializer(serializers.Serializer):
    email = serializers.EmailField()

class ChangePasswordSerializer(serializers.Serializer):
    old_password = serializers.CharField(write_only=True)
    new_password = serializers.CharField(write_only=True, min_length=8)

