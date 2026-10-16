from django.urls import path
from .views import TrackSearchView

urlpatterns = [
    path('search/', TrackSearchView.as_view(), name='music-search'),
]
