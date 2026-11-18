from rest_framework import viewsets, views, permissions, status, serializers
from rest_framework.response import Response
from rest_framework.decorators import action
from django.shortcuts import get_object_or_404
from django.db.models import Q, Max, Prefetch
from django.contrib.auth import get_user_model
from drf_spectacular.utils import extend_schema, extend_schema_view, inline_serializer, OpenApiResponse
from .models import Playlist, PlaylistMember, PlaylistTrack
from .serializers import (
    PlaylistSerializer, PlaylistTrackSerializer, PlaylistMemberSerializer,
    AddTrackSerializer, ReorderTrackSerializer,
    InviteMemberSerializer, ChangeRoleSerializer
)
from .services import (
    validate_playlist_access, reorder_playlist_track_atomic,
    broadcast_playlist_update, ConcurrentConflictError, playlists_visible_to
)
from apps.users.services import are_friends
from core.api_docs import ErrorAnswer, MessageAnswer, PremiumRequiredAnswer
from core.permissions import OnlyCreatorChanges
from core.plans import EDITOR_NEEDS_PREMIUM, LICENSE_NEEDS_PREMIUM, require_premium

User = get_user_model()

# The two things of a playlist that only a Premium owner can switch on (bonus VI.3, core/plans.py).
_PREMIUM_403 = OpenApiResponse(
    PremiumRequiredAnswer,
    description='The license (`requires_license`) is Premium only: `code` is `premium_required`.')


@extend_schema(tags=['Playlists & Collaborative Editor'])
@extend_schema_view(
    create=extend_schema(responses={201: PlaylistSerializer, 403: _PREMIUM_403}),
    update=extend_schema(responses={200: PlaylistSerializer, 403: _PREMIUM_403}),
    partial_update=extend_schema(responses={200: PlaylistSerializer, 403: _PREMIUM_403}),
)
class PlaylistViewSet(viewsets.ModelViewSet):
    serializer_class = PlaylistSerializer
    # Anybody who can see a playlist reads it; only its creator changes or deletes it (gap G1).
    permission_classes = [permissions.IsAuthenticated, OnlyCreatorChanges]
    creator_change_message = 'Only the playlist creator can change this playlist.'
    creator_delete_message = 'Only the playlist creator can delete this playlist.'
    # The id of the playlist is `{playlist_id}` in every address (`playlists/{playlist_id}/tracks/`
    # too), so the API docs give one name to one thing.
    lookup_url_kwarg = 'playlist_id'

    def get_queryset(self):
        if getattr(self, 'swagger_fake_view', False):
            # The API docs are made without a user: an empty list tells them the type of `id`.
            return Playlist.objects.none()
        playlists = playlists_visible_to(self.request.user)
        if self.action in ('list', 'retrieve', 'update', 'partial_update'):
            # These answers show the songs: they come all at once, with the name of who
            # added them (no query per song). The calls about members do not need them.
            playlists = playlists.prefetch_related(
                Prefetch('tracks', queryset=PlaylistTrack.objects.select_related('added_by').order_by('position'))
            )
        return playlists

    def perform_create(self, serializer):
        # "Only invited people can edit" is Premium only (bonus VI.3): a Free user makes playlists, open ones.
        if serializer.validated_data.get('requires_license'):
            require_premium(self.request.user, LICENSE_NEEDS_PREMIUM)
        playlist = serializer.save(creator=self.request.user)
        PlaylistMember.objects.create(playlist=playlist, user=self.request.user, role='OWNER')

    def perform_update(self, serializer):
        # The license goes from off to on: Premium only (bonus VI.3). A playlist that has it already keeps
        # it, and its owner can still change its title, even after going back to Free.
        if serializer.validated_data.get('requires_license') and not serializer.instance.requires_license:
            require_premium(self.request.user, LICENSE_NEEDS_PREMIUM)
        playlist = serializer.save()
        # After an update, `UpdateModelMixin` empties the prefetched songs of the playlist that
        # it loaded, and the answer shows the songs: load the playlist again, with its songs, all
        # at once (the names of who added them come with them).
        serializer.instance = self.get_queryset().get(pk=playlist.pk)

    @extend_schema(methods=['GET'], responses={200: PlaylistMemberSerializer(many=True)})
    @extend_schema(methods=['POST'], request=InviteMemberSerializer, responses={
        200: OpenApiResponse(MessageAnswer, description='The person is in the playlist with that role.'),
        403: OpenApiResponse(
            PremiumRequiredAnswer,
            description='Only the creator invites (`error` only); an EDITOR is Premium only (`code` is `premium_required`).'),
    })
    @action(detail=True, methods=['get', 'post'])
    def members(self, request, playlist_id=None):
        """
        `GET`: who is in the playlist (the owner first, then the editors, then the viewers),
        for anybody who can see the playlist. `POST`: invite somebody (or change their role
        with the same call), for the creator only.
        """
        playlist = self.get_object()
        if request.method == 'GET':
            return Response(self._members_of(playlist, request))

        if playlist.creator != request.user:
            return Response({'error': 'Only the playlist creator can invite members.'}, status=status.HTTP_403_FORBIDDEN)

        serializer = InviteMemberSerializer(data=request.data)
        if not serializer.is_valid():
            return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)

        target_user = get_object_or_404(User, id=serializer.validated_data['user_id'])
        if target_user.id == playlist.creator_id:
            # `update_or_create` would write EDITOR or VIEWER on the row of the owner.
            return Response({'error': 'The owner is already in the playlist.'}, status=status.HTTP_400_BAD_REQUEST)
        # Only a friend can be put in a playlist (gap G25): before, anybody could be, without being
        # a friend of the owner and without having agreed (it showed in their Library).
        if not are_friends(request.user, target_user):
            return Response({'error': 'You can only add your friends.'}, status=status.HTTP_400_BAD_REQUEST)
        # Making a friend an EDITOR is Premium only (bonus VI.3); a VIEWER is free. A friend who is an editor
        # already stays one: the same call changes nothing.
        role = serializer.validated_data['role']
        if role == 'EDITOR' and not PlaylistMember.objects.filter(playlist=playlist, user=target_user, role='EDITOR').exists():
            require_premium(request.user, EDITOR_NEEDS_PREMIUM)
        member, _ = PlaylistMember.objects.update_or_create(
            playlist=playlist,
            user=target_user,
            defaults={'role': role}
        )
        return Response({'message': f'{target_user.display_name} added to playlist with role {member.role}.'})

    @extend_schema(methods=['PATCH'], request=ChangeRoleSerializer, responses={
        200: PlaylistMemberSerializer,
        403: OpenApiResponse(
            PremiumRequiredAnswer,
            description='Only the creator changes roles (`error` only); an EDITOR is Premium only (`code` is `premium_required`).'),
    })
    @extend_schema(methods=['DELETE'], responses={200: OpenApiResponse(MessageAnswer, description='The member is out of the playlist.')})
    @action(detail=True, methods=['patch', 'delete'], url_path=r'members/(?P<user_id>[0-9a-fA-F-]{36})', url_name='member')
    def member(self, request, playlist_id=None, user_id=None):
        """
        One member of the playlist. `PATCH {role}`: change the role to EDITOR or VIEWER (the
        creator only). `DELETE`: remove the member (the creator can remove anybody, and a
        member can remove themselves: they leave). The owner can be neither changed nor
        removed.
        """
        playlist = self.get_object()
        is_creator = playlist.creator == request.user
        target_is_owner = str(playlist.creator_id) == str(user_id).lower()

        if request.method == 'PATCH':
            if not is_creator:
                return Response({'error': 'Only the playlist creator can change roles.'}, status=status.HTTP_403_FORBIDDEN)
            serializer = ChangeRoleSerializer(data=request.data)
            if not serializer.is_valid():
                return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)
            if target_is_owner:
                return Response({'error': 'The role of the owner cannot be changed.'}, status=status.HTTP_400_BAD_REQUEST)
            member = get_object_or_404(PlaylistMember, playlist=playlist, user_id=user_id)
            # A viewer becomes an EDITOR: Premium only (bonus VI.3).
            if serializer.validated_data['role'] == 'EDITOR' and member.role != 'EDITOR':
                require_premium(request.user, EDITOR_NEEDS_PREMIUM)
            member.role = serializer.validated_data['role']
            member.save(update_fields=['role'])
            return Response(PlaylistMemberSerializer(member, context={'request': request}).data)

        leaving = str(request.user.id) == str(user_id).lower()
        if not is_creator and not leaving:
            return Response({'error': 'Only the playlist creator can remove other members.'}, status=status.HTTP_403_FORBIDDEN)
        if target_is_owner:
            return Response({'error': 'The owner cannot be removed from the playlist.'}, status=status.HTTP_400_BAD_REQUEST)
        member = get_object_or_404(PlaylistMember, playlist=playlist, user_id=user_id)
        name = member.user.display_name
        member.delete()
        return Response({'message': 'You left the playlist.' if leaving else f'{name} removed from the playlist.'})

    def _members_of(self, playlist, request):
        """The members for the list: the owner first, then the editors, then the viewers (the oldest first)."""
        rows = list(playlist.members.select_related('user'))
        for row in rows:
            if row.user_id == playlist.creator_id:
                row.role = 'OWNER'
        if all(row.user_id != playlist.creator_id for row in rows):
            # No row for the creator (see `playlist_roles`): the list shows them anyway.
            rows.append(PlaylistMember(id=None, playlist=playlist, user=playlist.creator, role='OWNER', joined_at=playlist.created_at))
        rank = {'OWNER': 0, 'EDITOR': 1, 'VIEWER': 2}
        rows.sort(key=lambda row: (rank.get(row.role, 3), row.joined_at))
        return PlaylistMemberSerializer(rows, many=True, context={'request': request}).data

@extend_schema(tags=['Playlists & Collaborative Editor'])
class AddTrackToPlaylistView(views.APIView):
    """
    The songs of a playlist: `GET` lists them in their order, `POST` appends one.

    Both are at the same address, `playlists/{playlist_id}/tracks/`. (The list used to be an
    `@action` of the viewset at this same address, but this route comes first in
    `urls.py`, so the `GET` always reached this view, which had no `get`: a 405.)
    """
    permission_classes = [permissions.IsAuthenticated]

    @extend_schema(responses={200: PlaylistTrackSerializer(many=True)})
    def get(self, request, playlist_id):
        # The same rule as `GET playlists/{playlist_id}/`: a playlist that the user cannot see (a
        # private one, or one that does not exist) is a 404, so nobody learns that a
        # private playlist exists.
        playlist = get_object_or_404(playlists_visible_to(request.user), id=playlist_id)
        tracks = playlist.tracks.select_related('added_by').order_by('position')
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

    @extend_schema(responses={200: MessageAnswer, 403: ErrorAnswer})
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

    @extend_schema(
        request=ReorderTrackSerializer,
        responses={
            200: inline_serializer('ReorderAnswer', {
                'message': serializers.CharField(),
                'new_version': serializers.IntegerField(),
                'new_position': serializers.FloatField(),
            }),
            403: ErrorAnswer,
            # Somebody else moved a song first: the app reads the playlist again.
            409: inline_serializer('ReorderConflictAnswer', {
                'error': serializers.CharField(),
                'conflict': serializers.BooleanField(),
                'current_server_version': serializers.IntegerField(),
            }),
        },
    )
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
