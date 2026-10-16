from django.contrib import admin
from .models import EventRoom, EventTrack, TrackVote, EventInvite

class EventTrackInline(admin.TabularInline):
    model = EventTrack
    extra = 0
    readonly_fields = ('score', 'added_by', 'added_at')

@admin.register(EventRoom)
class EventRoomAdmin(admin.ModelAdmin):
    list_display = ('title', 'creator', 'is_public', 'requires_invite_license', 'requires_geo_time_license', 'created_at')
    list_filter = ('is_public', 'requires_invite_license', 'requires_geo_time_license')
    search_fields = ('title', 'creator__email')
    inlines = [EventTrackInline]

@admin.register(EventTrack)
class EventTrackAdmin(admin.ModelAdmin):
    list_display = ('title', 'artist', 'event', 'score', 'added_by', 'added_at')
    list_filter = ('event',)
    search_fields = ('title', 'artist', 'event__title')

@admin.register(TrackVote)
class TrackVoteAdmin(admin.ModelAdmin):
    list_display = ('user', 'event_track', 'value', 'created_at')

@admin.register(EventInvite)
class EventInviteAdmin(admin.ModelAdmin):
    list_display = ('event', 'user', 'created_at')
