from django.urls import path, include
from rest_framework.routers import DefaultRouter
from .views import MyProfileView, UserProfileDetailView, UserSearchView, FriendshipViewSet

router = DefaultRouter()
router.register(r'friendships', FriendshipViewSet, basename='friendship')

urlpatterns = [
    path('me/', MyProfileView.as_view(), name='user-me'),
    path('search/', UserSearchView.as_view(), name='user-search'),
    path('<uuid:pk>/', UserProfileDetailView.as_view(), name='user-detail'),
    path('', include(router.urls)),
]
