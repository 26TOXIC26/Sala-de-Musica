from django.core.cache import cache
from django.test import TestCase, override_settings
from django.contrib.auth import get_user_model
from rest_framework.test import APIClient
from rest_framework import status
from apps.authentication.models import EmailVerificationToken

User = get_user_model()

# The "too many tries" limit counts the calls. These tests make many calls from one
# address, so they count in memory (not in the Redis of the running backend) and
# every test starts with empty counts.
MEMORY_CACHE = {'default': {'BACKEND': 'django.core.cache.backends.locmem.LocMemCache'}}

@override_settings(CACHES=MEMORY_CACHE)
class AuthenticationTests(TestCase):
    def setUp(self):
        cache.clear()
        self.client = APIClient()
        self.register_url = '/api/auth/register/'
        self.login_url = '/api/auth/login/'
        self.verify_url = '/api/auth/verify-email/'

    def test_registration_and_verification_flow(self):
        # 1. Register unverified user
        data = {
            'email': 'testuser@42.fr',
            'password': 'SecurePassword123!',
            'display_name': 'Test User'
        }
        res = self.client.post(self.register_url, data)
        self.assertEqual(res.status_code, status.HTTP_201_CREATED)

        user = User.objects.get(email='testuser@42.fr')
        self.assertFalse(user.is_email_verified)

        # 2. Login should be rejected because email is not verified
        login_res = self.client.post(self.login_url, {
            'email': 'testuser@42.fr',
            'password': 'SecurePassword123!'
        })
        self.assertEqual(login_res.status_code, status.HTTP_403_FORBIDDEN)

        # 3. Verify email with token
        token_obj = EmailVerificationToken.objects.get(user=user)
        verify_res = self.client.post(self.verify_url, {'token': token_obj.token})
        self.assertEqual(verify_res.status_code, status.HTTP_200_OK)

        user.refresh_from_db()
        self.assertTrue(user.is_email_verified)

        # 4. Login succeeds now
        login_res = self.client.post(self.login_url, {
            'email': 'testuser@42.fr',
            'password': 'SecurePassword123!'
        })
        self.assertEqual(login_res.status_code, status.HTTP_200_OK)
        self.assertIn('tokens', login_res.data)
        self.assertIn('access', login_res.data['tokens'])

    def test_logout_and_token_blacklisting(self):
        user = User.objects.create_user(
            email='logoutuser@42.fr',
            password='Password123!',
            display_name='Logout Tester',
            is_email_verified=True
        )

        # 1. Login to get tokens
        login_res = self.client.post(self.login_url, {
            'email': 'logoutuser@42.fr',
            'password': 'Password123!'
        })
        self.assertEqual(login_res.status_code, status.HTTP_200_OK)
        access_token = login_res.data['tokens']['access']
        refresh_token = login_res.data['tokens']['refresh']

        # 2. Logout with refresh token
        self.client.credentials(HTTP_AUTHORIZATION=f'Bearer {access_token}')
        logout_res = self.client.post('/api/auth/logout/', {'refresh': refresh_token})
        self.assertEqual(logout_res.status_code, status.HTTP_200_OK)
        self.assertEqual(logout_res.data['message'], 'Logged out successfully.')

        # 3. Trying to use that blacklisted refresh token must now fail
        refresh_res = self.client.post('/api/auth/refresh/', {'refresh': refresh_token})
        self.assertEqual(refresh_res.status_code, status.HTTP_401_UNAUTHORIZED)

    def test_social_auth_login_and_registration(self):
        from unittest.mock import patch
        from apps.authentication.models import SocialAccount

        mock_profile = {
            'provider_user_id': 'google-123456789',
            'email': 'socialuser@gmail.com',
            'name': 'Social User',
            'picture': 'https://example.com/avatar.jpg'
        }

        with patch('apps.authentication.views.verify_google_token', return_value=mock_profile):
            # 1. First time sign-in creates user and links Google
            res = self.client.post('/api/auth/social/', {
                'provider': 'google',
                'token': 'valid-fake-token'
            })
            self.assertEqual(res.status_code, status.HTTP_200_OK)
            self.assertIn('tokens', res.data)
            self.assertEqual(res.data['user']['email'], 'socialuser@gmail.com')

            # Verify user in DB
            user = User.objects.get(email='socialuser@gmail.com')
            self.assertTrue(user.is_email_verified)
            self.assertTrue(SocialAccount.objects.filter(user=user, provider='google', provider_user_id='google-123456789').exists())

            # 2. Subsequent sign-in logs into the same user
            res_repeat = self.client.post('/api/auth/social/', {
                'provider': 'google',
                'token': 'valid-fake-token'
            })
            self.assertEqual(res_repeat.status_code, status.HTTP_200_OK)
            self.assertEqual(res_repeat.data['user']['id'], str(user.id))

    def test_social_account_linking_to_existing_user(self):
        from unittest.mock import patch
        from apps.authentication.models import SocialAccount

        # Create an existing email/password user
        user = User.objects.create_user(
            email='existinguser@42.fr',
            password='Password123!',
            display_name='Existing User',
            is_email_verified=True
        )

        login_res = self.client.post(self.login_url, {
            'email': 'existinguser@42.fr',
            'password': 'Password123!'
        })
        access_token = login_res.data['tokens']['access']

        mock_google = {
            'provider_user_id': 'google-999888',
            'email': 'different_email@gmail.com',
            'name': 'Google Persona',
            'picture': None
        }

        with patch('apps.authentication.views.verify_google_token', return_value=mock_google):
            # Link Google account while authenticated
            self.client.credentials(HTTP_AUTHORIZATION=f'Bearer {access_token}')
            link_res = self.client.post('/api/auth/social/', {
                'provider': 'google',
                'token': 'valid-google-linking-token'
            })
            self.assertEqual(link_res.status_code, status.HTTP_200_OK)
            self.assertEqual(link_res.data['message'], 'Google account linked successfully.')

            # Verify SocialAccount row belongs to this user
            self.assertTrue(SocialAccount.objects.filter(user=user, provider='google', provider_user_id='google-999888').exists())

            # Log out or drop auth headers: now log in via Google -> resolves to existinguser@42.fr!
            self.client.credentials()
            social_login = self.client.post('/api/auth/social/', {
                'provider': 'google',
                'token': 'valid-google-linking-token'
            })
            self.assertEqual(social_login.status_code, status.HTTP_200_OK)
            self.assertEqual(social_login.data['user']['email'], 'existinguser@42.fr')

    def test_resend_verification_flow(self):
        from apps.authentication.services import send_verification_email
        user = User.objects.create_user(
            email='unverified_resend@42.fr',
            password='Password123!',
            display_name='Unverified Resend',
            is_email_verified=False
        )
        send_verification_email(user)
        token_before = EmailVerificationToken.objects.get(user=user)

        res = self.client.post('/api/auth/resend-verification/', {'email': 'unverified_resend@42.fr'})
        self.assertEqual(res.status_code, status.HTTP_200_OK)

        token_after = EmailVerificationToken.objects.get(user=user)
        self.assertNotEqual(token_before.token, token_after.token)

    def test_change_password_and_me_endpoints(self):
        user = User.objects.create_user(
            email='pwdchange@42.fr',
            password='OldPassword123!',
            display_name='Password Changer',
            is_email_verified=True
        )

        login_res = self.client.post(self.login_url, {
            'email': 'pwdchange@42.fr',
            'password': 'OldPassword123!'
        })
        token = login_res.data['tokens']['access']
        self.client.credentials(HTTP_AUTHORIZATION=f'Bearer {token}')

        # 1. Test /api/auth/me/
        me_res = self.client.get('/api/auth/me/')
        self.assertEqual(me_res.status_code, status.HTTP_200_OK)
        self.assertEqual(me_res.data['email'], 'pwdchange@42.fr')

        # 2. Test /api/auth/change-password/ with wrong old password
        bad_change = self.client.post('/api/auth/change-password/', {
            'old_password': 'WrongPassword!',
            'new_password': 'BrandNewPassword123!'
        })
        self.assertEqual(bad_change.status_code, status.HTTP_400_BAD_REQUEST)

        # 3. Test /api/auth/change-password/ with correct password
        good_change = self.client.post('/api/auth/change-password/', {
            'old_password': 'OldPassword123!',
            'new_password': 'BrandNewPassword123!'
        })
        self.assertEqual(good_change.status_code, status.HTTP_200_OK)

        # 4. Old password fails, new password succeeds
        self.client.credentials()
        fail_login = self.client.post(self.login_url, {
            'email': 'pwdchange@42.fr',
            'password': 'OldPassword123!'
        })
        self.assertEqual(fail_login.status_code, status.HTTP_401_UNAUTHORIZED)

        ok_login = self.client.post(self.login_url, {
            'email': 'pwdchange@42.fr',
            'password': 'BrandNewPassword123!'
        })
        self.assertEqual(ok_login.status_code, status.HTTP_200_OK)

