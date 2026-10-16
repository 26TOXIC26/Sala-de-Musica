from rest_framework import serializers
from .models import AuditLog

class AuditLogSerializer(serializers.ModelSerializer):
    username = serializers.CharField(source='user.display_name', read_only=True)

    class Meta:
        model = AuditLog
        fields = [
            'id', 'user', 'username', 'platform', 'device_model',
            'app_version', 'method', 'endpoint', 'status_code',
            'ip_address', 'duration_ms', 'timestamp'
        ]
