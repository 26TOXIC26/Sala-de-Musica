from django.urls import path, include
from rest_framework.routers import DefaultRouter
from .views import EventRoomViewSet, PlaybackView, SuggestTrackView, VoteTrackView

router = DefaultRouter()
router.register(r'', EventRoomViewSet, basename='event-room')

urlpatterns = [
    path('<uuid:event_id>/playback/', PlaybackView.as_view(), name='event-playback'),
    path('<uuid:event_id>/tracks/', SuggestTrackView.as_view(), name='event-suggest-track'),
    path('<uuid:event_id>/tracks/<uuid:track_id>/vote/', VoteTrackView.as_view(), name='event-vote-track'),
    path('', include(router.urls)),
]
