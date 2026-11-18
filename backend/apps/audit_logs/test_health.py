from django.test import TestCase
from rest_framework import status
from rest_framework.test import APIClient

from apps.audit_logs.models import AuditLog

HEALTH = '/api/health/'


class HealthTests(TestCase):
    def setUp(self):
        self.client = APIClient()

    def test_it_says_ok_to_anybody_without_a_login(self):
        res = self.client.get(HEALTH)

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual(res.json(), {'status': 'ok'})

    def test_a_wrong_token_does_not_make_it_a_401(self):
        self.client.credentials(HTTP_AUTHORIZATION='Bearer not-a-token')

        self.assertEqual(self.client.get(HEALTH).status_code, status.HTTP_200_OK)

    def test_it_does_not_use_the_database(self):
        with self.assertNumQueries(0):
            self.client.get(HEALTH)

    def test_it_is_not_in_the_audit_log_but_the_other_calls_are(self):
        headers = {'HTTP_X_CLIENT_PLATFORM': 'Android', 'HTTP_X_DEVICE_MODEL': 'Pixel 8', 'HTTP_X_APP_VERSION': '1.0.0'}

        for _ in range(3):
            self.client.get(HEALTH, **headers)
        self.assertEqual(AuditLog.objects.count(), 0)

        self.client.get('/api/auth/me/', **headers)
        self.assertEqual(AuditLog.objects.count(), 1)
        self.assertEqual(AuditLog.objects.get().endpoint, '/api/auth/me/')

    def test_only_a_get_is_allowed(self):
        for method in ('post', 'put', 'patch', 'delete'):
            res = getattr(self.client, method)(HEALTH)
            self.assertEqual(res.status_code, status.HTTP_405_METHOD_NOT_ALLOWED, method)

    def test_it_is_in_the_api_docs_and_needs_no_login(self):
        docs = self.client.get('/api/schema/', {'format': 'json'}).json()

        operation = docs['paths'][HEALTH]['get']
        self.assertIn('200', operation['responses'])
        self.assertEqual(operation.get('security'), [{}])
