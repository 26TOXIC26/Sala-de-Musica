import json
from datetime import timedelta

from django.contrib.auth import get_user_model
from django.core.management.base import BaseCommand
from django.db import transaction
from django.utils import timezone
from rest_framework_simplejwt.tokens import RefreshToken

from apps.audit_logs.models import AuditLog
from apps.devices.models import Device, DeviceDelegation
from apps.events.models import EventRoom, EventTrack
from apps.playlists.models import Playlist, PlaylistMember, PlaylistTrack
from apps.users.models import Friendship

User = get_user_model()

EMAIL_PREFIX = 'k6-load-'
TITLE_PREFIX = 'K6 Load '
DEVICE = 'Pixel 8 K6 Benchmark Worker'
PHONE_NAME = f'{TITLE_PREFIX}Phone'


class Command(BaseCommand):
    help = 'Make (or with --clean remove) the data of the k6 load test, and print it as JSON.'

    def add_arguments(self, parser):
        parser.add_argument('--users', type=int, default=50)
        parser.add_argument('--songs', type=int, default=20)
        parser.add_argument('--clean', action='store_true')

    def handle(self, *args, **options):
        if options['clean']:
            self.stdout.write(json.dumps(self.clean()))
            return
        self.clean()
        self.stdout.write(json.dumps(self.make(options['users'], options['songs'])))

    def clean(self):
        removed = {
            'logs': AuditLog.objects.filter(device_model=DEVICE).delete()[0],
            'rooms': EventRoom.objects.filter(title__startswith=TITLE_PREFIX).delete()[0],
            'playlists': Playlist.objects.filter(title__startswith=TITLE_PREFIX).delete()[0],
            'devices': Device.objects.filter(name__startswith=TITLE_PREFIX).delete()[0],
            'users': User.objects.filter(email__startswith=EMAIL_PREFIX).delete()[0],
        }
        return {'removed': removed}

    @transaction.atomic
    def make(self, user_count, song_count):
        users = [
            User.objects.create_user(
                email=f'{EMAIL_PREFIX}{n:03d}@42.fr',
                password=None,
                display_name=f'K6 User {n:03d}',
                is_email_verified=True,
            )
            for n in range(user_count)
        ]
        owner = users[0]
        room = EventRoom.objects.create(title=f'{TITLE_PREFIX}Room', creator=owner, is_public=True)
        songs = [
            EventTrack.objects.create(
                event=room, track_id=str(1000 + n), title=f'Song {n}', artist='K6', duration_sec=30,
                added_by=owner)
            for n in range(song_count)
        ]
        playlist = Playlist.objects.create(title=f'{TITLE_PREFIX}Playlist', creator=owner, is_public=True)
        for n in range(song_count):
            PlaylistTrack.objects.create(
                playlist=playlist, track_id=str(2000 + n), title=f'Song {n}', artist='K6', duration_sec=30,
                position=1000.0 * (n + 1), added_by=owner)
        PlaylistMember.objects.create(playlist=playlist, user=owner, role='OWNER')
        for user in users[1:]:
            PlaylistMember.objects.create(playlist=playlist, user=user, role='EDITOR')
        phone = Device.objects.create(
            owner=owner, client_id='k6-load-device', name=PHONE_NAME, platform='Android',
            app_version='1.0.0', player_connections=1,
            last_seen=timezone.now() + timedelta(hours=6),
            now_playing={'track': None, 'playing': False})
        Friendship.objects.bulk_create([
            Friendship(sender=owner, receiver=user, status='ACCEPTED') for user in users[1:]])
        DeviceDelegation.objects.bulk_create([
            DeviceDelegation(device=phone, user=user, scope=DeviceDelegation.FULL) for user in users[1:]])
        return {
            'event_id': str(room.id),
            'track_ids': [str(song.id) for song in songs],
            'playlist_id': str(playlist.id),
            'device_id': str(phone.id),
            'tokens': [str(RefreshToken.for_user(user).access_token) for user in users],
        }
