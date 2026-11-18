"""
`POST /api/logs/`: the actions of the app that make no call of their own (play, pause, the next song,
the look, the address of the server) are in the log too, with the platform, the device and the version
of the app (subject V.6: *any action on the mobile application must generate logs on the back-end*).
"""
from django.contrib.auth import get_user_model
from django.core.cache import cache
from django.test import TestCase, override_settings
from rest_framework.test import APIClient

from apps.audit_logs.actions import CLIENT_ACTIONS
from apps.audit_logs.models import AuditLog

User = get_user_model()

HEADERS = {
    'HTTP_X_CLIENT_PLATFORM': 'Android',
    'HTTP_X_DEVICE_MODEL': 'Pixel 8',
    'HTTP_X_APP_VERSION': '1.0.0+1',
}

# The actions are limited ("too many"): these tests count in memory, not in the Redis of the backend.
MEMORY_CACHE = {'default': {'BACKEND': 'django.core.cache.backends.locmem.LocMemCache'}}


@override_settings(CACHES=MEMORY_CACHE)
class ClientActionTests(TestCase):
    def setUp(self):
        cache.clear()
        self.alice = User.objects.create_user(
            email='alice-actions@42.fr', password='Password123!', display_name='Alice', is_email_verified=True)
        self.client = APIClient()

    def act(self, body, client=None):
        return (client or self.client).post('/api/logs/', body, format='json', **HEADERS)

    def test_an_action_of_a_user_is_one_row_with_the_device(self):
        self.client.force_authenticate(user=self.alice)

        res = self.act({'action': 'player.pause', 'detail': 'Get Lucky - Daft Punk'})

        self.assertEqual(res.status_code, 201)
        self.assertEqual(res.json(), {'message': 'The action is in the log.'})
        rows = AuditLog.objects.filter(endpoint='/api/logs/')
        self.assertEqual(rows.count(), 1)
        row = rows.get()
        self.assertEqual(row.action, 'player.pause')
        self.assertEqual(row.detail, 'Get Lucky - Daft Punk')
        self.assertEqual(row.user, self.alice)
        self.assertEqual((row.platform, row.device_model, row.app_version), ('Android', 'Pixel 8', '1.0.0+1'))
        self.assertEqual((row.method, row.status_code), ('POST', 201))

    def test_an_action_before_the_login_is_logged_with_no_user(self):
        res = self.act({'action': 'app.open'})

        self.assertEqual(res.status_code, 201)
        row = AuditLog.objects.get(endpoint='/api/logs/')
        self.assertEqual(row.action, 'app.open')
        self.assertEqual(row.detail, '')
        self.assertIsNone(row.user)

    def test_every_action_of_the_list_is_taken(self):
        self.client.force_authenticate(user=self.alice)

        for action in CLIENT_ACTIONS:
            self.assertEqual(self.act({'action': action}).status_code, 201, action)

        self.assertEqual(
            set(AuditLog.objects.filter(endpoint='/api/logs/').values_list('action', flat=True)),
            set(CLIENT_ACTIONS),
        )

    def test_an_action_that_is_not_in_the_list_is_refused(self):
        self.client.force_authenticate(user=self.alice)

        for body in ({'action': 'player.explode'}, {'action': ''}, {}, {'detail': 'no action'}):
            res = self.act(body)
            self.assertEqual(res.status_code, 400, body)
            self.assertIn('action', res.json())

        # The refused calls are logged like any call, but with no action.
        self.assertEqual(set(AuditLog.objects.values_list('action', flat=True)), {''})

    def test_a_detail_that_is_too_long_is_refused(self):
        self.client.force_authenticate(user=self.alice)

        self.assertEqual(self.act({'action': 'player.play', 'detail': 'x' * 200}).status_code, 201)
        res = self.act({'action': 'player.play', 'detail': 'x' * 201})

        self.assertEqual(res.status_code, 400)
        self.assertIn('detail', res.json())

    def test_the_list_shows_the_action_and_its_detail(self):
        self.client.force_authenticate(user=self.alice)
        self.act({'action': 'settings.theme', 'detail': 'dark'})

        rows = self.client.get('/api/logs/').json()

        mine = [row for row in rows if row['endpoint'] == '/api/logs/' and row['method'] == 'POST']
        self.assertEqual(len(mine), 1)
        self.assertEqual((mine[0]['action'], mine[0]['detail']), ('settings.theme', 'dark'))

    def test_the_list_still_needs_a_login(self):
        self.assertEqual(self.client.get('/api/logs/').status_code, 401)

    def test_a_flood_of_actions_is_stopped(self):
        self.client.force_authenticate(user=self.alice)

        answers = [self.act({'action': 'player.next'}).status_code for _ in range(121)]

        self.assertEqual(answers[:120], [201] * 120)
        self.assertEqual(answers[120], 429)
        # The list is not limited by the actions.
        self.assertEqual(self.client.get('/api/logs/').status_code, 200)

    def test_the_other_calls_have_no_action(self):
        self.client.force_authenticate(user=self.alice)

        self.client.get('/api/auth/me/', **HEADERS)

        row = AuditLog.objects.get(endpoint='/api/auth/me/')
        self.assertEqual((row.action, row.detail), ('', ''))

    def test_the_docs_list_the_actions(self):
        docs = APIClient().get('/api/schema/', {'format': 'json'}).json()

        post = docs['paths']['/api/logs/']['post']
        name = post['requestBody']['content']['application/json']['schema']['$ref'].split('/')[-1]
        action = docs['components']['schemas'][name]['properties']['action']
        self.assertIn('201', post['responses'])
        for each in CLIENT_ACTIONS:
            self.assertIn(each, action['description'])
