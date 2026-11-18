from rest_framework import viewsets, views, permissions, status, serializers
from rest_framework.response import Response
from rest_framework.decorators import action
from django.shortcuts import get_object_or_404
from django.db.models import Q
from django.contrib.auth import get_user_model
from drf_spectacular.utils import extend_schema, inline_serializer
from .models import EventRoom, EventTrack, EventInvite
from apps.users.services import are_friends
from core.api_docs import ErrorAnswer
from . import playback
from .serializers import (
    EventRoomSerializer, EventTrackSerializer, PlaybackAnswerSerializer,
    SuggestTrackSerializer, VotePayloadSerializer,
    InviteUserSerializer
)
from .services import (
    validate_voting_eligibility, cast_track_vote_atomic,
    broadcast_queue_update, events_visible_to, user_can_see_event,
    PRIVATE_EVENT_MESSAGE
)
from core.permissions import OnlyCreatorChanges

User = get_user_model()

@extend_schema(tags=['Events & Live Voting'])
class EventRoomViewSet(viewsets.ModelViewSet):
    serializer_class = EventRoomSerializer
    # Anybody who can see an event reads it; only its host (the creator) changes or deletes it (gap G1).
    permission_classes = [permissions.IsAuthenticated, OnlyCreatorChanges]
    creator_change_message = 'Only the event host can change this event.'
    creator_delete_message = 'Only the event host can delete this event.'
    # The id of the room is `{event_id}` in every address (`events/{event_id}/tracks/` too), so the
    # API docs give one name to one thing.
    lookup_url_kwarg = 'event_id'

    def get_queryset(self):
        if getattr(self, 'swagger_fake_view', False):
            # The API docs are made without a user: an empty list tells them the type of `id`.
            return EventRoom.objects.none()
        # Public events, events created by the user, and events they are invited to
        return events_visible_to(self.request.user)

    def perform_create(self, serializer):
        serializer.save(creator=self.request.user)

    @action(detail=True, methods=['get'])
    def queue(self, request, event_id=None):
        """Get the live ranked queue of tracks for this event."""
        event = self.get_object()
        tracks = event.tracks.select_related('added_by').order_by('-score', 'added_at')
        serializer = EventTrackSerializer(tracks, many=True, context={'request': request})
        return Response(serializer.data)

    @action(detail=True, methods=['post'])
    def invite(self, request, event_id=None):
        """Invite a friend to a private/licensed event."""
        event = self.get_object()
        if event.creator != request.user:
            return Response({'error': 'Only the event host can send invites.'}, status=status.HTTP_403_FORBIDDEN)

        serializer = InviteUserSerializer(data=request.data)
        if not serializer.is_valid():
            return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)

        target_user = get_object_or_404(User, id=serializer.validated_data['user_id'])
        # Only a friend can be invited (gap G25, the same rule as the playlists).
        if not are_friends(request.user, target_user):
            return Response({'error': 'You can only invite your friends.'}, status=status.HTTP_400_BAD_REQUEST)
        EventInvite.objects.get_or_create(event=event, user=target_user)
        return Response({'message': f'{target_user.display_name} has been invited to the event.'})

    @action(detail=False, methods=['get'])
    def invitations(self, request):
        """List event rooms that the user was invited to and hasn't accepted or declined yet."""
        events = EventRoom.objects.filter(
            invitations__user=request.user,
            invitations__is_accepted=False
        ).order_by('-created_at')
        serializer = EventRoomSerializer(events, many=True, context={'request': request})
        return Response(serializer.data)

    # The words of an address are joined by `-`, like every other address of the API
    # (`forgot-password/`, `shared-with-me/`); it was `accept_invite/` until 2026-11-18.
    @action(detail=True, methods=['post'], url_path='accept-invite')
    def accept_invite(self, request, event_id=None):
        """Accept an invitation to this event."""
        event = self.get_object()
        invite = EventInvite.objects.filter(event=event, user=request.user).first()
        if not invite:
            return Response({'error': 'No invitation found for this event.'}, status=status.HTTP_404_NOT_FOUND)
        invite.is_accepted = True
        invite.save(update_fields=['is_accepted'])
        return Response({'message': 'Invitation accepted.', 'is_accepted': True})

    @action(detail=True, methods=['post'], url_path='decline-invite')
    def decline_invite(self, request, event_id=None):
        """Decline/delete an invitation to this event."""
        event = self.get_object()
        EventInvite.objects.filter(event=event, user=request.user).delete()
        return Response({'message': 'Invitation declined.'})

@extend_schema(tags=['Events & Live Voting'])
class PlaybackView(views.APIView):
    """
    What plays in the room now, on the clock of the server: the song, since when, and how far it is.

    Everybody in a room hears the same song at the same moment: a phone plays this song from this
    position and does not choose by itself. The same message comes by the WebSocket of the room
    (`type` `PLAYBACK`) every time the song changes. A room that does not exist, or a private one that the
    user cannot see, is a 404.
    """
    permission_classes = [permissions.IsAuthenticated]

    @extend_schema(responses={200: PlaybackAnswerSerializer})
    def get(self, request, event_id):
        # The same rule as the other calls of an event: a private room that the user cannot see is a 404.
        event = get_object_or_404(events_visible_to(request.user), id=event_id)
        return Response(playback.state_payload(event.id))

@extend_schema(tags=['Events & Live Voting'])
class SuggestTrackView(views.APIView):
    """
    Suggest and add a new song to the live event queue.
    """
    permission_classes = [permissions.IsAuthenticated]

    @extend_schema(request=SuggestTrackSerializer, responses={201: EventTrackSerializer})
    def post(self, request, event_id):
        event = get_object_or_404(EventRoom, id=event_id)

        # Only somebody who can see the event may suggest a song for it (the same
        # rule as voting, gap G5).
        if not user_can_see_event(event, request.user):
            return Response({'error': PRIVATE_EVENT_MESSAGE}, status=status.HTTP_403_FORBIDDEN)

        serializer = SuggestTrackSerializer(data=request.data)
        if not serializer.is_valid():
            return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)

        # Check if already in queue
        existing = EventTrack.objects.filter(event=event, track_id=serializer.validated_data['track_id']).first()
        if existing:
            return Response({'error': 'Track is already in the queue. You can upvote it!'}, status=status.HTTP_400_BAD_REQUEST)

        track = EventTrack.objects.create(
            event=event,
            track_id=serializer.validated_data['track_id'],
            title=serializer.validated_data['title'],
            artist=serializer.validated_data['artist'],
            album_art_url=serializer.validated_data.get('album_art_url'),
            preview_audio_url=serializer.validated_data.get('preview_audio_url'),
            duration_sec=serializer.validated_data.get('duration_sec', 0),
            added_by=request.user,
            score=0
        )

        # Broadcast queue update to all WebSocket listeners
        broadcast_queue_update(event.id)
        # A room that waited for its first song starts now: everybody in it is told.
        playback.after_queue_change(event.id)

        return Response(EventTrackSerializer(track, context={'request': request}).data, status=status.HTTP_201_CREATED)

@extend_schema(tags=['Events & Live Voting'])
class VoteTrackView(views.APIView):
    """
    Cast an upvote (+1) or downvote (-1) on a track.
    Enforces geo-fencing, time windows, and concurrency locks.
    """
    permission_classes = [permissions.IsAuthenticated]

    @extend_schema(
        request=VotePayloadSerializer,
        responses={
            200: inline_serializer('VoteAnswer', {
                'track_id': serializers.UUIDField(),
                'new_score': serializers.IntegerField(),
                'my_vote': serializers.IntegerField(help_text='1, -1, or 0 (the same vote again takes it back).'),
            }),
            403: ErrorAnswer,
        },
    )
    def post(self, request, event_id, track_id):
        event = get_object_or_404(EventRoom, id=event_id)
        track = get_object_or_404(EventTrack, id=track_id, event=event)

        serializer = VotePayloadSerializer(data=request.data)
        if not serializer.is_valid():
            return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)

        # 1. License & Geo/Time Eligibility Check
        eligible, message = validate_voting_eligibility(
            event=event,
            user=request.user,
            client_lat=serializer.validated_data.get('latitude'),
            client_lng=serializer.validated_data.get('longitude')
        )
        if not eligible:
            return Response({'error': message}, status=status.HTTP_403_FORBIDDEN)

        # 2. Concurrency-safe atomic vote
        updated_track, user_vote = cast_track_vote_atomic(
            event_track_id=track.id,
            user=request.user,
            vote_value=serializer.validated_data['value']
        )

        # 3. Broadcast real-time queue reorder to all connected WebSocket room participants
        broadcast_queue_update(event.id)

        return Response({
            'track_id': str(updated_track.id),
            'new_score': updated_track.score,
            'my_vote': user_vote
        }, status=status.HTTP_200_OK)
