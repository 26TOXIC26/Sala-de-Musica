from drf_spectacular.utils import extend_schema, inline_serializer
from rest_framework import permissions, serializers
from rest_framework.response import Response
from rest_framework.views import APIView


@extend_schema(
    tags=['Health'],
    responses={200: inline_serializer('HealthAnswer', {'status': serializers.CharField()})},
)
class HealthView(APIView):
    authentication_classes = []
    permission_classes = [permissions.AllowAny]

    def get(self, request):
        return Response({'status': 'ok'})
