from django.contrib import admin
from .models import Playlist, PlaylistMember, PlaylistTrack

class PlaylistTrackInline(admin.TabularInline):
    model = PlaylistTrack
    extra = 0
    readonly_fields = ('added_by', 'added_at')

class PlaylistMemberInline(admin.TabularInline):
    model = PlaylistMember
    extra = 0

@admin.register(Playlist)
class PlaylistAdmin(admin.ModelAdmin):
    list_display = ('title', 'creator', 'is_public', 'requires_license', 'version', 'created_at')
    list_filter = ('is_public', 'requires_license')
    search_fields = ('title', 'creator__email')
    inlines = [PlaylistTrackInline, PlaylistMemberInline]

@admin.register(PlaylistTrack)
class PlaylistTrackAdmin(admin.ModelAdmin):
    list_display = ('position', 'title', 'artist', 'playlist', 'added_by')
    list_filter = ('playlist',)
    search_fields = ('title', 'artist')

@admin.register(PlaylistMember)
class PlaylistMemberAdmin(admin.ModelAdmin):
    list_display = ('playlist', 'user', 'role', 'joined_at')
