from rest_framework import views, permissions, status
from rest_framework.response import Response
from drf_spectacular.utils import extend_schema, OpenApiParameter
from core.api_docs import ErrorAnswer
from .services import MusicService, MusicServiceUnavailable
from .serializers import TrackResultSerializer

# How many songs one search may ask for (gap G22).
MOST_SONGS = 50

@extend_schema(tags=['Music Search'])
class TrackSearchView(views.APIView):
    """
    Search songs from Deezer API and return normalized track metadata and audio previews.
    """
    permission_classes = [permissions.IsAuthenticated]

    @extend_schema(
        parameters=[
            OpenApiParameter('q', str, description='Search query e.g. "Daft Punk"'),
            OpenApiParameter('limit', int, description='Max results: a whole number from 1 to 50 (default: 20)'),
        ],
        responses={200: TrackResultSerializer(many=True), 400: ErrorAnswer, 503: ErrorAnswer}
    )
    def get(self, request):
        query = request.query_params.get('q', '').strip()
        limit = request.query_params.get('limit', '20')
        # A whole number from 1 to 50 (gap G22): `abc` or `3.5` crashed (500), and 0 or -1 gave
        # what Deezer chose.
        if not limit.isdigit() or not 1 <= int(limit) <= MOST_SONGS:
            return Response({'error': f'limit must be a whole number from 1 to {MOST_SONGS}.'},
                            status=status.HTTP_400_BAD_REQUEST)
        try:
            results = MusicService.search_tracks(query=query, limit=int(limit))
        except MusicServiceUnavailable:
            return Response({'error': 'The music service is not available.'},
                            status=status.HTTP_503_SERVICE_UNAVAILABLE)
        serializer = TrackResultSerializer(results, many=True)
        return Response(serializer.data)


@extend_schema(tags=['Music Search'])
class TrackPreviewView(views.APIView):
    """
    Fetch a fresh 30-second audio preview URL for a Deezer track ID.
    Also proactively refreshes any saved EventTrack or PlaylistTrack preview URL in the database.
    """
    permission_classes = [permissions.AllowAny]

    @extend_schema(
        responses={200: {'type': 'object', 'properties': {'track_id': {'type': 'string'}, 'preview_audio_url': {'type': 'string'}}}}
    )
    def get(self, request, track_id):
        track_id_str = str(track_id).strip()
        if not track_id_str.isdigit():
            return Response({'error': 'Invalid track ID.'}, status=status.HTTP_400_BAD_REQUEST)
        preview = MusicService.get_track_preview(track_id_str)
        if not preview:
            return Response({'error': 'Preview not available for this track.'}, status=status.HTTP_404_NOT_FOUND)

        try:
            from apps.events.models import EventTrack
            EventTrack.objects.filter(track_id=track_id_str).update(preview_audio_url=preview)
        except Exception:
            pass

        return Response({'track_id': track_id_str, 'preview_audio_url': preview})
