from django.urls import path

from .views import (
    CommandView, DelegateView, DeviceDetailView, DeviceListView, RevokeView, SharedWithMeView,
)

urlpatterns = [
    path('', DeviceListView.as_view(), name='device-list'),
    path('shared-with-me/', SharedWithMeView.as_view(), name='device-shared-with-me'),
    path('<uuid:device_id>/', DeviceDetailView.as_view(), name='device-detail'),
    path('<uuid:device_id>/delegate/', DelegateView.as_view(), name='device-delegate'),
    path('<uuid:device_id>/delegate/<uuid:user_id>/', RevokeView.as_view(), name='device-revoke'),
    path('<uuid:device_id>/command/', CommandView.as_view(), name='device-command'),
]
