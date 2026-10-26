from rest_framework import viewsets, views, permissions, status
from rest_framework.response import Response
from rest_framework.decorators import action
from django.shortcuts import get_object_or_404
from django.db.models import Q, Max
from django.contrib.auth import get_user_model
from drf_spectacular.utils import extend_schema
from .models import Playlist, PlaylistMember, PlaylistTrack
from .serializers import (
    PlaylistSerializer, PlaylistTrackSerializer,
    AddTrackSerializer, ReorderTrackSerializer,
    InviteMemberSerializer
)
from .services import (
    validate_playlist_access, reorder_playlist_track_atomic,
    broadcast_playlist_update, ConcurrentConflictError, playlists_visible_to
)

User = get_user_model()

@extend_schema(tags=['Playlists & Collaborative Editor'])
class PlaylistViewSet(viewsets.ModelViewSet):
    serializer_class = PlaylistSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        return playlists_visible_to(self.request.user)

    def perform_create(self, serializer):
        playlist = serializer.save(creator=self.request.user)
        PlaylistMember.objects.create(playlist=playlist, user=self.request.user, role='OWNER')

    @action(detail=True, methods=['post'])
    def members(self, request, pk=None):
        playlist = self.get_object()
        if playlist.creator != request.user:
            return Response({'error': 'Only the playlist creator can invite members.'}, status=status.HTTP_403_FORBIDDEN)

        serializer = InviteMemberSerializer(data=request.data)
        if not serializer.is_valid():
            return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)

        target_user = get_object_or_404(User, id=serializer.validated_data['user_id'])
        member, _ = PlaylistMember.objects.update_or_create(
            playlist=playlist,
            user=target_user,
            defaults={'role': serializer.validated_data['role']}
        )
        return Response({'message': f'{target_user.display_name} added to playlist with role {member.role}.'})

@extend_schema(tags=['Playlists & Collaborative Editor'])
class AddTrackToPlaylistView(views.APIView):
    """
    The songs of a playlist: `GET` lists them in their order, `POST` appends one.

    Both are at the same address, `playlists/{id}/tracks/`. (The list used to be an
    `@action` of the viewset at this same address, but this route comes first in
    `urls.py`, so the `GET` always reached this view, which had no `get`: a 405.)
    """
    permission_classes = [permissions.IsAuthenticated]

    @extend_schema(responses={200: PlaylistTrackSerializer(many=True)})
    def get(self, request, playlist_id):
        # The same rule as `GET playlists/{id}/`: a playlist that the user cannot see (a
        # private one, or one that does not exist) is a 404, so nobody learns that a
        # private playlist exists.
        playlist = get_object_or_404(playlists_visible_to(request.user), id=playlist_id)
        tracks = playlist.tracks.all().order_by('position')
        return Response(PlaylistTrackSerializer(tracks, many=True).data)

    @extend_schema(request=AddTrackSerializer, responses={201: PlaylistTrackSerializer})
    def post(self, request, playlist_id):
        playlist = get_object_or_404(Playlist, id=playlist_id)
        allowed, msg = validate_playlist_access(playlist, request.user, require_edit=True)
        if not allowed:
            return Response({'error': msg}, status=status.HTTP_403_FORBIDDEN)

        serializer = AddTrackSerializer(data=request.data)
        if not serializer.is_valid():
            return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)

        # Determine last position
        last_track = playlist.tracks.order_by('-position').first()
        new_pos = (last_track.position + 1000.0) if last_track else 1000.0

        track = PlaylistTrack.objects.create(
            playlist=playlist,
            track_id=serializer.validated_data['track_id'],
            title=serializer.validated_data['title'],
            artist=serializer.validated_data['artist'],
            album_art_url=serializer.validated_data.get('album_art_url'),
            preview_audio_url=serializer.validated_data.get('preview_audio_url'),
            duration_sec=serializer.validated_data.get('duration_sec', 0),
            position=new_pos,
            added_by=request.user
        )

        # Broadcast live update
        broadcast_playlist_update(playlist.id)

        return Response(PlaylistTrackSerializer(track).data, status=status.HTTP_201_CREATED)

@extend_schema(tags=['Playlists & Collaborative Editor'])
class RemoveTrackFromPlaylistView(views.APIView):
    """
    Remove a track from the collaborative playlist.
    """
    permission_classes = [permissions.IsAuthenticated]

    def delete(self, request, playlist_id, track_id):
        playlist = get_object_or_404(Playlist, id=playlist_id)
        allowed, msg = validate_playlist_access(playlist, request.user, require_edit=True)
        if not allowed:
            return Response({'error': msg}, status=status.HTTP_403_FORBIDDEN)

        track = get_object_or_404(PlaylistTrack, id=track_id, playlist=playlist)
        track.delete()

        broadcast_playlist_update(playlist.id)
        return Response({'message': 'Track removed from playlist.'}, status=status.HTTP_200_OK)

@extend_schema(tags=['Playlists & Collaborative Editor'])
class ReorderTrackView(views.APIView):
    """
    Collaborative drag-and-drop reorder with Optimistic Concurrency Control (OCC).
    Returns 409 Conflict if another user reordered first, triggering client resync.
    """
    permission_classes = [permissions.IsAuthenticated]

    @extend_schema(request=ReorderTrackSerializer)
    def put(self, request, playlist_id):
        playlist = get_object_or_404(Playlist, id=playlist_id)
        allowed, msg = validate_playlist_access(playlist, request.user, require_edit=True)
        if not allowed:
            return Response({'error': msg}, status=status.HTTP_403_FORBIDDEN)

        serializer = ReorderTrackSerializer(data=request.data)
        if not serializer.is_valid():
            return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)

        track_id = serializer.validated_data['track_id']
        prev_pos = serializer.validated_data.get('prev_position')
        next_pos = serializer.validated_data.get('next_position')
        expected_version = serializer.validated_data['expected_version']

        try:
            new_version, new_position = reorder_playlist_track_atomic(
                playlist_id=playlist.id,
                track_id=track_id,
                user=request.user,
                prev_pos=prev_pos,
                next_pos=next_pos,
                expected_version=expected_version
            )
            # Broadcast updated state to all connected room members
            broadcast_playlist_update(playlist.id, new_version=new_version)

            return Response({
                'message': 'Track reordered successfully.',
                'new_version': new_version,
                'new_position': new_position
            }, status=status.HTTP_200_OK)

        except ConcurrentConflictError as err:
            return Response({
                'error': str(err),
                'conflict': True,
                'current_server_version': playlist.version
            }, status=status.HTTP_409_CONFLICT)
