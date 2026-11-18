import time
import logging
from django.utils.deprecation import MiddlewareMixin

logger = logging.getLogger('audit')

NOT_LOGGED_PATHS = ('/api/health/',)

class AuditLoggingMiddleware(MiddlewareMixin):
    def process_request(self, request):
        request.start_time = time.time()
        request.client_platform = request.headers.get('x-client-platform', 'Unknown')
        request.device_model = request.headers.get('x-device-model', 'Unknown')
        request.app_version = request.headers.get('x-app-version', 'Unknown')

    def process_response(self, request, response):
        if request.path in NOT_LOGGED_PATHS:
            return response
        duration_ms = 0
        if hasattr(request, 'start_time'):
            duration_ms = int((time.time() - request.start_time) * 1000)

        platform = getattr(request, 'client_platform', 'Unknown')
        device = getattr(request, 'device_model', 'Unknown')
        version = getattr(request, 'app_version', 'Unknown')
        user = getattr(request, 'user', None)
        user_id = user.id if (user and user.is_authenticated) else None

        action = getattr(request, 'audit_action', '')
        detail = getattr(request, 'audit_detail', '')

        what = f" {action}" if action else ''
        print(f"[AUDIT] [{platform} | {device} | v{version}] {request.method} {request.path}{what} -> {response.status_code} ({duration_ms}ms)")

        if request.path.startswith('/api/'):
            try:
                from apps.audit_logs.models import AuditLog
                ip = request.META.get('HTTP_X_FORWARDED_FOR', request.META.get('REMOTE_ADDR', '127.0.0.1'))
                if ',' in ip:
                    ip = ip.split(',')[0].strip()

                AuditLog.objects.create(
                    user_id=user_id,
                    platform=platform,
                    device_model=device,
                    app_version=version,
                    method=request.method,
                    endpoint=request.path,
                    action=action,
                    detail=detail,
                    status_code=response.status_code,
                    ip_address=ip,
                    duration_ms=duration_ms
                )
            except Exception as e:
                pass

        return response
