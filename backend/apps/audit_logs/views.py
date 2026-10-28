from rest_framework import generics, permissions
from drf_spectacular.utils import extend_schema
from .models import AuditLog
from .serializers import AuditLogSerializer

@extend_schema(tags=['Audit Logs'])
class AuditLogListView(generics.ListAPIView):
    """
    The last 100 log rows of the user who asks (for the defense demo and the audit trail),
    the newest first.

    Gap G4 (fixed in 6.7): it gave the rows of every user, with their IP addresses. Now a
    user sees only their own rows; a row of a request with no login belongs to nobody and
    is not shown. The admin sees every row in /admin.
    """
    serializer_class = AuditLogSerializer
    permission_classes = [permissions.IsAuthenticated]

    #: How many rows the list gives at most.
    limit = 100

    def get_queryset(self):
        # The model gives the newest rows first (`Meta.ordering`).
        return AuditLog.objects.filter(user=self.request.user)[:self.limit]
