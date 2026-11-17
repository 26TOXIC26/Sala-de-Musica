from django.conf import settings
from django.contrib import admin
from django.urls import path, include, re_path
from django.views.decorators.cache import cache_control
from django.views.static import serve
from drf_spectacular.views import SpectacularAPIView, SpectacularSwaggerView, SpectacularRedocView

from core.health import HealthView

@cache_control(public=True, max_age=31536000, immutable=True)
def media_file(request, path):
    """Sends a picture that a user uploaded. A picture has a random name and a new picture never takes the
    name of the old one, so a phone may keep it for a year. `serve` is the simple way to send a file, fine for
    this project; a real server would let a web server (nginx) or a storage service send the folder
    `MEDIA_ROOT`. The folder is read at each call, so a test can use a folder of its own."""
    return serve(request, path, document_root=settings.MEDIA_ROOT)


urlpatterns = [
    # Admin Interface (Useful for evaluator to inspect live records)
    path('admin/', admin.site.urls),

    # Interactive Swagger OpenAPI Documentation
    path('api/schema/', SpectacularAPIView.as_view(), name='schema'),
    path('api/docs/', SpectacularSwaggerView.as_view(url_name='schema'), name='swagger-ui'),
    path('api/redoc/', SpectacularRedocView.as_view(url_name='schema'), name='redoc'),

    # Is the server there? (The question of the red strip of the app, bonus VI.4.)
    path('api/health/', HealthView.as_view(), name='health'),

    # Application Domain Endpoints
    path('api/auth/', include('apps.authentication.urls')),
    path('api/users/', include('apps.users.urls')),
    path('api/music/', include('apps.music.urls')),
    path('api/events/', include('apps.events.urls')),
    path('api/playlists/', include('apps.playlists.urls')),
    path('api/logs/', include('apps.audit_logs.urls')),
    path('api/devices/', include('apps.devices.urls')),

    # The pictures that the users upload (profile photos, mini phase 8.1). Only the names that the upload makes
    # (`avatars/` + 32 hex characters + `.jpg` or `.png`) are sent (mini phase 8.8): any other file that would
    # land in the folder one day, and any other address, is a 404.
    re_path(r'^media/(?P<path>avatars/[0-9a-f]{32}\.(?:jpg|png))$', media_file),
]
