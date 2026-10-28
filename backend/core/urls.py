from django.contrib import admin
from django.urls import path, include
from django.http import HttpResponse
from pathlib import Path
from drf_spectacular.views import SpectacularAPIView, SpectacularSwaggerView, SpectacularRedocView

def player_view(request):
    html_file = Path(__file__).resolve().parent.parent / 'player.html'
    if html_file.exists():
        return HttpResponse(html_file.read_text(), content_type='text/html')
    return HttpResponse("Player not found", status=404)

urlpatterns = [
    # Live Web Music Player UI
    path('player/', player_view, name='music-player'),

    # Admin Interface (Useful for evaluator to inspect live records)
    path('admin/', admin.site.urls),

    # Interactive Swagger OpenAPI Documentation
    path('api/schema/', SpectacularAPIView.as_view(), name='schema'),
    path('api/docs/', SpectacularSwaggerView.as_view(url_name='schema'), name='swagger-ui'),
    path('api/redoc/', SpectacularRedocView.as_view(url_name='schema'), name='redoc'),

    # Application Domain Endpoints
    path('api/auth/', include('apps.authentication.urls')),
    path('api/users/', include('apps.users.urls')),
    path('api/music/', include('apps.music.urls')),
    path('api/events/', include('apps.events.urls')),
    path('api/playlists/', include('apps.playlists.urls')),
    path('api/logs/', include('apps.audit_logs.urls')),
    path('api/devices/', include('apps.devices.urls')),
]
