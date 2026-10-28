from django.contrib import admin
from .models import Device, DeviceDelegation

class DeviceDelegationInline(admin.TabularInline):
    model = DeviceDelegation
    extra = 0

@admin.register(Device)
class DeviceAdmin(admin.ModelAdmin):
    list_display = ('name', 'owner', 'platform', 'app_version', 'player_connections', 'last_seen', 'created_at')
    list_filter = ('platform',)
    search_fields = ('name', 'owner__email')
    inlines = [DeviceDelegationInline]

@admin.register(DeviceDelegation)
class DeviceDelegationAdmin(admin.ModelAdmin):
    list_display = ('device', 'user', 'scope', 'created_at')
    list_filter = ('scope',)
