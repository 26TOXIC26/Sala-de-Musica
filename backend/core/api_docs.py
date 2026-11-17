"""
The shapes of the answers that the views write by hand (a `dict` in a `Response`), for the API
docs only (Swagger at `/api/docs/`). Nothing here checks or changes an answer: a view still
builds its own `dict`, and these classes only tell the docs which fields come back.
"""
from rest_framework import serializers


class MessageAnswer(serializers.Serializer):
    """`{"message": "..."}`: the call worked, and a sentence says what it did."""

    message = serializers.CharField()


class ErrorAnswer(serializers.Serializer):
    """`{"error": "..."}`: the call was refused, and a sentence says why."""

    error = serializers.CharField()


class PremiumRequiredAnswer(serializers.Serializer):
    """
    `{"error": "...", "code": "premium_required"}`: the call needs the Premium offer (bonus VI.3). The
    user switches with `POST users/me/plan/` and can then make the same call again.
    """

    error = serializers.CharField()
    code = serializers.CharField(help_text='Always `premium_required`: the app reads it to offer the switch.')


class TokensAnswer(serializers.Serializer):
    """The two JWT tokens of a login: `access` for each call, `refresh` to get a new `access`."""

    refresh = serializers.CharField()
    access = serializers.CharField()
