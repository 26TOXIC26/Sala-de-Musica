from rest_framework import generics, permissions
from drf_spectacular.utils import extend_schema
from .models import AuditLog
from .serializers import AuditLogSerializer

@extend_schema(tags=['Audit Logs'])
class AuditLogListView(generics.ListAPIView):
    """
    List historical mobile device logs (for defense demo and audit trail).
    """
    queryset = AuditLog.objects.all()[:100]
    serializer_class = AuditLogSerializer
    permission_classes = [permissions.IsAuthenticated]
