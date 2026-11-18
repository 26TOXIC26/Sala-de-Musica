from drf_spectacular.utils import OpenApiResponse, extend_schema
from rest_framework import generics, permissions, status
from rest_framework.response import Response
from rest_framework.throttling import ScopedRateThrottle

from core.api_docs import MessageAnswer
from .models import AuditLog
from .serializers import AuditLogSerializer, ClientActionSerializer


@extend_schema(tags=['Audit Logs'])
class AuditLogListView(generics.ListAPIView):
    """
    `GET`: the last 100 log rows of the user who asks (for the defense demo and the audit trail), the
    newest first. `POST`: writes in the log an action of the app that makes no call of its own (play,
    pause, the next song...), with the platform, the device and the version of the app of the headers
    `X-Client-Platform`, `X-Device-Model` and `X-App-Version`, like every call.

    Gap G4 (fixed in 6.7): `GET` gave the rows of every user, with their IP addresses. Now a user sees
    only their own rows; a row of a request with no login belongs to nobody and is not shown. The admin
    sees every row in /admin.
    """
    serializer_class = AuditLogSerializer
    #: How many rows the list gives at most.
    limit = 100

    def get_permissions(self):
        # An action can happen before the login (the app is opened, the address of the server is
        # changed): it is logged too, with no user. The list is only for the user of the rows.
        if self.request.method == 'POST':
            return [permissions.AllowAny()]
        return [permissions.IsAuthenticated()]

    def get_throttles(self):
        # The actions are limited (`client_action`), the list is not.
        if self.request.method == 'POST':
            self.throttle_scope = 'client_action'
            return [ScopedRateThrottle()]
        return []

    def get_queryset(self):
        if getattr(self, 'swagger_fake_view', False):
            return AuditLog.objects.none()
        # The model gives the newest rows first (`Meta.ordering`).
        return AuditLog.objects.filter(user=self.request.user)[:self.limit]

    @extend_schema(
        request=ClientActionSerializer,
        responses={
            201: OpenApiResponse(MessageAnswer, description='The action is in the log.'),
            400: OpenApiResponse(description='An action that is not in the list, or a detail that is too long.'),
            429: OpenApiResponse(description='More than 120 actions in a minute.'),
        },
    )
    def post(self, request):
        serializer = ClientActionSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        # The row itself is written by `core.middleware.AuditLoggingMiddleware`, like the row of every
        # call (one row per request, with the headers and the user): this only tells it the action.
        request._request.audit_action = serializer.validated_data['action']
        request._request.audit_detail = serializer.validated_data.get('detail', '')
        return Response({'message': 'The action is in the log.'}, status=status.HTTP_201_CREATED)
