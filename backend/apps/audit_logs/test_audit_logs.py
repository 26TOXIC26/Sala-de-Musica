from django.test import TestCase
from rest_framework.test import APIClient
from apps.audit_logs.models import AuditLog

class AuditLogMiddlewareTests(TestCase):
    def setUp(self):
        self.client = APIClient()

    def test_audit_log_captures_device_headers(self):
        # Fire an API request with the 3 mandatory headers
        headers = {
            'HTTP_X_CLIENT_PLATFORM': 'iOS',
            'HTTP_X_DEVICE_MODEL': 'iPhone 15 Pro Max',
            'HTTP_X_APP_VERSION': '2.1.0',
        }

        # Any public endpoint
        self.client.get('/api/auth/verify-email/?token=dummy', **headers)

        # Check if an AuditLog row was persisted
        log_entry = AuditLog.objects.filter(device_model='iPhone 15 Pro Max').first()
        self.assertIsNotNone(log_entry)
        self.assertEqual(log_entry.platform, 'iOS')
        self.assertEqual(log_entry.app_version, '2.1.0')
        self.assertEqual(log_entry.endpoint, '/api/auth/verify-email/')


class OnlyMyLogRowsTests(TestCase):
    """Gap G4 (fixed in 6.7): `GET logs/` gives only the rows of the user who asks."""

    def setUp(self):
        from datetime import timedelta
        from django.contrib.auth import get_user_model
        from django.utils import timezone

        User = get_user_model()
        self.client = APIClient()
        self.alice = User.objects.create_user(
            email='alice-logs@42.fr', password='Password123!', display_name='Alice', is_email_verified=True)
        self.bob = User.objects.create_user(
            email='bob-logs@42.fr', password='Password123!', display_name='Bob', is_email_verified=True)
        self.staff = User.objects.create_user(
            email='staff-logs@42.fr', password='Password123!', display_name='Staff', is_email_verified=True,
            is_staff=True)
        # All the rows are in the past (the request of a test writes its own row, now).
        self.start = timezone.now() - timedelta(hours=3)

        def row(user, minute, ip='10.0.0.1', endpoint='/api/events/'):
            log = AuditLog.objects.create(
                user=user, platform='Web', device_model='Chrome', app_version='0.1.0', method='GET',
                endpoint=endpoint, status_code=200, ip_address=ip)
            # A known time, so the order is sure.
            AuditLog.objects.filter(pk=log.pk).update(timestamp=self.start + timedelta(minutes=minute))
            return log

        self.row = row
        self.alice_old = row(self.alice, 1, ip='10.0.0.11', endpoint='/api/playlists/')
        self.alice_new = row(self.alice, 3, ip='10.0.0.12', endpoint='/api/events/')
        self.bob_row = row(self.bob, 2, ip='10.0.0.99', endpoint='/api/users/me/')
        self.nobody = row(None, 4, ip='10.0.0.77', endpoint='/api/auth/login/')

    def _ids(self, response):
        return [r['id'] for r in response.json()]

    def test_a_user_sees_only_their_own_rows_the_newest_first(self):
        self.client.force_authenticate(user=self.alice)
        response = self.client.get('/api/logs/')

        self.assertEqual(response.status_code, 200)
        self.assertEqual(self._ids(response), [self.alice_new.id, self.alice_old.id])
        self.assertTrue(all(r['user'] == str(self.alice.id) or r['user'] == self.alice.id for r in response.json()))

    def test_the_ip_addresses_of_others_are_not_given(self):
        self.client.force_authenticate(user=self.alice)
        body = self.client.get('/api/logs/').content.decode()

        self.assertNotIn('10.0.0.99', body)
        self.assertNotIn('10.0.0.77', body)
        self.assertIn('10.0.0.12', body)

    def test_the_other_user_sees_only_theirs(self):
        self.client.force_authenticate(user=self.bob)
        response = self.client.get('/api/logs/')

        self.assertEqual(self._ids(response), [self.bob_row.id])

    def test_rows_of_requests_with_no_login_belong_to_nobody(self):
        for user in (self.alice, self.bob, self.staff):
            self.client.force_authenticate(user=user)
            self.assertNotIn(self.nobody.id, self._ids(self.client.get('/api/logs/')))

    def test_a_staff_user_also_sees_only_their_own_rows_here(self):
        # The admin reads every row in /admin, not through the API.
        self.client.force_authenticate(user=self.staff)

        self.assertEqual(self._ids(self.client.get('/api/logs/')), [])

    def test_no_login_is_refused(self):
        response = self.client.get('/api/logs/')

        self.assertEqual(response.status_code, 401)

    def test_at_most_the_last_100_rows(self):
        for minute in range(10, 115):
            self.row(self.alice, minute)
        self.client.force_authenticate(user=self.alice)
        newest = [log.id for log in AuditLog.objects.filter(user=self.alice).order_by('-timestamp')[:100]]

        ids = self._ids(self.client.get('/api/logs/'))

        self.assertEqual(len(ids), 100)
        self.assertEqual(ids, newest)
        self.assertNotIn(self.alice_old.id, ids)
