from django.conf import settings
from django.contrib import admin
from django.urls import path, include, re_path
from django.views.decorators.cache import cache_control
from django.views.static import serve
from drf_spectacular.views import SpectacularAPIView, SpectacularSwaggerView, SpectacularRedocView

from core.health import HealthView

@cache_control(public=True, max_age=31536000, immutable=True)
def media_file(request, path):
    return serve(request, path, document_root=settings.MEDIA_ROOT)


urlpatterns = [
    path('admin/', admin.site.urls),

    path('api/schema/', SpectacularAPIView.as_view(), name='schema'),
    path('api/docs/', SpectacularSwaggerView.as_view(url_name='schema'), name='swagger-ui'),
    path('api/redoc/', SpectacularRedocView.as_view(url_name='schema'), name='redoc'),

    path('api/health/', HealthView.as_view(), name='health'),

    path('api/auth/', include('apps.authentication.urls')),
    path('api/users/', include('apps.users.urls')),
    path('api/music/', include('apps.music.urls')),
    path('api/events/', include('apps.events.urls')),
    path('api/playlists/', include('apps.playlists.urls')),
    path('api/logs/', include('apps.audit_logs.urls')),
    path('api/devices/', include('apps.devices.urls')),

    re_path(r'^media/(?P<path>avatars/[0-9a-f]{32}\.(?:jpg|png))$', media_file),
]
