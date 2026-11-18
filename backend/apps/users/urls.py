from django.urls import path, include
from rest_framework.routers import DefaultRouter
from .views import MyAvatarView, MyPlanView, MyProfileView, UserProfileDetailView, UserSearchView, FriendshipViewSet

router = DefaultRouter()
router.register(r'friendships', FriendshipViewSet, basename='friendship')

urlpatterns = [
    path('me/', MyProfileView.as_view(), name='user-me'),
    path('me/avatar/', MyAvatarView.as_view(), name='user-me-avatar'),
    path('me/plan/', MyPlanView.as_view(), name='user-me-plan'),
    path('search/', UserSearchView.as_view(), name='user-search'),
    path('<uuid:user_id>/', UserProfileDetailView.as_view(), name='user-detail'),
    path('', include(router.urls)),
]
