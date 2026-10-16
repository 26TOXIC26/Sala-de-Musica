from django.urls import path, include
from rest_framework.routers import DefaultRouter
from .views import (
    PlaylistViewSet, AddTrackToPlaylistView,
    RemoveTrackFromPlaylistView, ReorderTrackView
)

router = DefaultRouter()
router.register(r'', PlaylistViewSet, basename='playlist')

urlpatterns = [
    path('<uuid:playlist_id>/tracks/', AddTrackToPlaylistView.as_view(), name='playlist-add-track'),
    path('<uuid:playlist_id>/tracks/<uuid:track_id>/', RemoveTrackFromPlaylistView.as_view(), name='playlist-remove-track'),
    path('<uuid:playlist_id>/reorder/', ReorderTrackView.as_view(), name='playlist-reorder-track'),
    path('', include(router.urls)),
]
