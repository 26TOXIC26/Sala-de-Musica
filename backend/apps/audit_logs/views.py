from drf_spectacular.utils import OpenApiResponse, extend_schema
from rest_framework import generics, permissions, status
from rest_framework.response import Response
from rest_framework.throttling import ScopedRateThrottle

from core.api_docs import MessageAnswer
from .models import AuditLog
from .serializers import AuditLogSerializer, ClientActionSerializer


@extend_schema(tags=['Audit Logs'])
class AuditLogListView(generics.ListAPIView):
    serializer_class = AuditLogSerializer
    limit = 100

    def get_permissions(self):
        if self.request.method == 'POST':
            return [permissions.AllowAny()]
        return [permissions.IsAuthenticated()]

    def get_throttles(self):
        if self.request.method == 'POST':
            self.throttle_scope = 'client_action'
            return [ScopedRateThrottle()]
        return []

    def get_queryset(self):
        if getattr(self, 'swagger_fake_view', False):
            return AuditLog.objects.none()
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
        request._request.audit_action = serializer.validated_data['action']
        request._request.audit_detail = serializer.validated_data.get('detail', '')
        return Response({'message': 'The action is in the log.'}, status=status.HTTP_201_CREATED)
