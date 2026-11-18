from rest_framework import serializers


class MessageAnswer(serializers.Serializer):
    message = serializers.CharField()


class ErrorAnswer(serializers.Serializer):
    error = serializers.CharField()


class PremiumRequiredAnswer(serializers.Serializer):
    error = serializers.CharField()
    code = serializers.CharField(help_text='Always `premium_required`: the app reads it to offer the switch.')


class TokensAnswer(serializers.Serializer):
    refresh = serializers.CharField()
    access = serializers.CharField()
