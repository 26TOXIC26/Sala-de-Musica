"""The data of the load test (6.9): `loadtest_data` makes it, and `--clean` removes only it."""
import io
import json

from django.contrib.auth import get_user_model
from django.core.management import call_command
from django.test import TestCase
from rest_framework_simplejwt.tokens import AccessToken

from apps.audit_logs.models import AuditLog
from apps.events.models import EventRoom, EventTrack
from apps.playlists.models import Playlist, PlaylistMember, PlaylistTrack

User = get_user_model()


def run(*args):
    out = io.StringIO()
    call_command('loadtest_data', *args, stdout=out)
    return json.loads(out.getvalue())


class LoadTestDataTests(TestCase):
    def setUp(self):
        # Demo data that must never be touched.
        self.maya = User.objects.create_user(
            email='maya@42.fr', password='Password123!', display_name='Maya', is_email_verified=True)
        self.room = EventRoom.objects.create(title='Rooftop', creator=self.maya)
        self.playlist = Playlist.objects.create(title='Late Night', creator=self.maya)
        self.log = AuditLog.objects.create(
            user=self.maya, platform='Web', device_model='Chrome', app_version='1', method='GET',
            endpoint='/api/events/', status_code=200)

    def test_it_makes_users_a_room_and_a_playlist_with_one_token_each(self):
        data = run('--users', '3', '--songs', '4')

        users = User.objects.filter(email__startswith='k6-load-')
        self.assertEqual(users.count(), 3)
        room = EventRoom.objects.get(id=data['event_id'])
        self.assertTrue(room.is_public)
        self.assertEqual(sorted(data['track_ids']), sorted(str(t.id) for t in EventTrack.objects.filter(event=room)))
        playlist = Playlist.objects.get(id=data['playlist_id'])
        self.assertEqual(PlaylistTrack.objects.filter(playlist=playlist).count(), 4)
        roles = sorted(PlaylistMember.objects.filter(playlist=playlist).values_list('role', flat=True))
        self.assertEqual(roles, ['EDITOR', 'EDITOR', 'OWNER'])
        token_users = {str(AccessToken(token)['user_id']) for token in data['tokens']}
        self.assertEqual(token_users, {str(user.id) for user in users})

    def test_making_it_again_starts_from_nothing(self):
        run('--users', '2', '--songs', '2')
        run('--users', '2', '--songs', '2')

        self.assertEqual(User.objects.filter(email__startswith='k6-load-').count(), 2)
        self.assertEqual(EventRoom.objects.filter(title__startswith='K6 Load ').count(), 1)

    def test_clean_removes_only_the_data_of_the_test(self):
        run('--users', '2', '--songs', '2')
        k6 = User.objects.filter(email__startswith='k6-load-').first()
        AuditLog.objects.create(
            user=k6, platform='Android', device_model='Pixel 8 K6 Benchmark Worker', app_version='1.0.0',
            method='GET', endpoint='/api/events/', status_code=200)

        run('--clean')

        self.assertFalse(User.objects.filter(email__startswith='k6-load-').exists())
        self.assertFalse(EventRoom.objects.filter(title__startswith='K6 Load ').exists())
        self.assertFalse(Playlist.objects.filter(title__startswith='K6 Load ').exists())
        self.assertFalse(AuditLog.objects.filter(device_model='Pixel 8 K6 Benchmark Worker').exists())
        # The demo data is still there.
        self.assertTrue(User.objects.filter(pk=self.maya.pk).exists())
        self.assertTrue(EventRoom.objects.filter(pk=self.room.pk).exists())
        self.assertTrue(Playlist.objects.filter(pk=self.playlist.pk).exists())
        self.assertTrue(AuditLog.objects.filter(pk=self.log.pk).exists())
