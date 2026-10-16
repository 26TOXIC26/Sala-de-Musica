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
