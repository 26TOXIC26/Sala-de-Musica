import json

from django.contrib.auth import get_user_model
from django.core.management.base import BaseCommand
from django.db import transaction
from rest_framework_simplejwt.tokens import RefreshToken

from apps.audit_logs.models import AuditLog
from apps.events.models import EventRoom, EventTrack
from apps.playlists.models import Playlist, PlaylistMember, PlaylistTrack

User = get_user_model()

#: Every row made here has this mark, so `--clean` finds them all (and nothing else).
EMAIL_PREFIX = 'k6-load-'
TITLE_PREFIX = 'K6 Load '
#: The device header that the k6 script sends (its log rows are removed with --clean).
DEVICE = 'Pixel 8 K6 Benchmark Worker'


class Command(BaseCommand):
    """
    The data of the load test (mini phase 6.9, subject V.7): users, a public room with songs
    (Music Track Vote) and a public playlist with songs where every user is an editor (Music
    Playlist Editor). It prints a JSON file for k6: the ids and one access token per user.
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
        return {
            'event_id': str(room.id),
            'track_ids': [str(song.id) for song in songs],
            'playlist_id': str(playlist.id),
            'tokens': [str(RefreshToken.for_user(user).access_token) for user in users],
        }
