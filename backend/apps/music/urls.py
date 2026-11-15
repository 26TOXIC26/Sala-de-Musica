from django.urls import path
from .views import TrackSearchView, TrackPreviewView

urlpatterns = [
    path('search/', TrackSearchView.as_view(), name='music-search'),
    path('tracks/<str:track_id>/preview/', TrackPreviewView.as_view(), name='track-preview'),
]
