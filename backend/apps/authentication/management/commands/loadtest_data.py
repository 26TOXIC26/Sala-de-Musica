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

#: Every row made here has this mark, so `--clean` finds them all (and nothing else).
EMAIL_PREFIX = 'k6-load-'
TITLE_PREFIX = 'K6 Load '
#: The device header that the k6 script sends (its log rows are removed with --clean).
DEVICE = 'Pixel 8 K6 Benchmark Worker'
#: The phone that the friends control (Music Control Delegation). Its name starts with TITLE_PREFIX.
PHONE_NAME = f'{TITLE_PREFIX}Phone'


class Command(BaseCommand):
    """
    The data of the load test (mini phase 6.9, subject V.7): users, a public room with songs
    (Music Track Vote), a public playlist with songs where every user is an editor (Music
    Playlist Editor), and a phone that is online and whose first user has given the full control
    to every other user, who are all their friends (Music Control Delegation). It prints a JSON
    file for k6: the ids and one access token per user.
    `--clean` removes all of it, and the log rows of the load test. The demo data is never
    touched: every row has the mark `k6-load-` (emails) or `K6 Load ` (titles).
    """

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
            # The phone goes first, with its delegations: the users (and their friendships) go
            # after it, so no friendship that ends has a delegation left to close.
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
        # Music Control Delegation. The phone of the first user is online for the whole test: a
        # real phone is heard every 20 seconds and k6 opens no WebSocket, so it was heard "in the
        # future" (the backend only asks that it was heard less than 70 seconds ago). Every other
        # user is an accepted friend with the full control. The rows are made in one go (no
        # signal: they are only data, and a friendship that is made keeps its delegations).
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
