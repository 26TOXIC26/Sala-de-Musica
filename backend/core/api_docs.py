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


class TokensAnswer(serializers.Serializer):
    """The two JWT tokens of a login: `access` for each call, `refresh` to get a new `access`."""

    refresh = serializers.CharField()
    access = serializers.CharField()
