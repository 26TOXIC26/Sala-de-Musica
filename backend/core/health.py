from drf_spectacular.utils import extend_schema, inline_serializer
from rest_framework import permissions, serializers
from rest_framework.response import Response
from rest_framework.views import APIView


@extend_schema(
    tags=['Health'],
    responses={200: inline_serializer('HealthAnswer', {'status': serializers.CharField()})},
)
class HealthView(APIView):
    """
    `GET /api/health/`: the server is there. It answers `{"status": "ok"}` to anybody, with no login and
    no database, and **it is not written in the audit log** (`core/middleware.py`).

    The app asks it one question before it shows the red strip *You're offline* (bonus VI.4): a call that
    failed, or a socket that closed, is only a doubt, and this answer says whether the server is really
    out of reach. A server that answers anything else (an older backend has no such address: a 404) is
    there too.
    """

    # No login, no token (a wrong token must not make this a 401), and no throttle: the answer is the
    # same for everybody and costs nothing.
    authentication_classes = []
    permission_classes = [permissions.AllowAny]

    def get(self, request):
        return Response({'status': 'ok'})
