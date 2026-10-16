from rest_framework import views, permissions
from rest_framework.response import Response
from drf_spectacular.utils import extend_schema, OpenApiParameter
from .services import MusicService
from .serializers import TrackResultSerializer

@extend_schema(tags=['Music Search'])
class TrackSearchView(views.APIView):
    """
    Search songs from Deezer API and return normalized track metadata and audio previews.
    """
    permission_classes = [permissions.IsAuthenticated]

    @extend_schema(
        parameters=[
            OpenApiParameter('q', str, description='Search query e.g. "Daft Punk"'),
            OpenApiParameter('limit', int, description='Max results (default: 20)'),
        ],
        responses={200: TrackResultSerializer(many=True)}
    )
    def get(self, request):
        query = request.query_params.get('q', '').strip()
        limit = int(request.query_params.get('limit', 20))
        results = MusicService.search_tracks(query=query, limit=limit)
        serializer = TrackResultSerializer(results, many=True)
        return Response(serializer.data)
