from django.contrib import admin
from .models import AuditLog

@admin.register(AuditLog)
class AuditLogAdmin(admin.ModelAdmin):
    list_display = ('timestamp', 'platform', 'device_model', 'app_version', 'method', 'endpoint', 'action', 'status_code', 'duration_ms', 'user')
    list_filter = ('platform', 'status_code', 'method', 'action')
    search_fields = ('device_model', 'endpoint', 'action', 'detail', 'user__email', 'user__display_name')
    readonly_fields = [f.name for f in AuditLog._meta.fields]

    def has_add_permission(self, request):
        return False

    def has_delete_permission(self, request, obj=None):
        return False
