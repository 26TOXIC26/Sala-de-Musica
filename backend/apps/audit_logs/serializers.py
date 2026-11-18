from rest_framework import serializers
from .actions import CLIENT_ACTIONS, DETAIL_MAX_LENGTH
from .models import AuditLog

class AuditLogSerializer(serializers.ModelSerializer):
    username = serializers.CharField(source='user.display_name', read_only=True)

    class Meta:
        model = AuditLog
        fields = [
            'id', 'user', 'username', 'platform', 'device_model',
            'app_version', 'method', 'endpoint', 'action', 'detail', 'status_code',
            'ip_address', 'duration_ms', 'timestamp'
        ]


class ClientActionSerializer(serializers.Serializer):
    """An action of the app that makes no call of its own (see `actions.py`)."""
    action = serializers.ChoiceField(
        choices=sorted(CLIENT_ACTIONS),
        help_text='What the user did: ' + '; '.join(f'`{name}`: {meaning}' for name, meaning in CLIENT_ACTIONS.items()),
    )
    detail = serializers.CharField(
        max_length=DETAIL_MAX_LENGTH, required=False, allow_blank=True,
        help_text='More about it, for the person who reads the log (the song, the new look, the new address).',
    )
