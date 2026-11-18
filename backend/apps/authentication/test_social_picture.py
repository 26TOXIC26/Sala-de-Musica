"""
The picture of the Google account is the picture of the profile: the user who signs in with Google has the same
picture as in Gmail, at every sign in (a new picture in Google is the new picture here), unless the user uploaded
their own photo (an upload always wins). Google writes the size of its pictures at the end of the address
(`=s96-c`): the app asks for a bigger one, so it is sharp on the big picture of the profile.
"""
import shutil
import tempfile
from io import BytesIO
from unittest.mock import Mock, patch

from django.contrib.auth import get_user_model
from django.core.cache import cache
from django.core.files.uploadedfile import SimpleUploadedFile
from django.test import SimpleTestCase, TestCase, override_settings
from PIL import Image
from rest_framework import status
from rest_framework.test import APIClient

from apps.authentication.models import SocialAccount
from apps.authentication.services import (
    GOOGLE_PICTURE_SIDE, PICTURE_ADDRESS_MAX, adopt_social_picture, big_google_picture, verify_google_token,
)
from apps.users.avatars import avatar_address

User = get_user_model()

MEMORY_CACHE = {'default': {'BACKEND': 'django.core.cache.backends.locmem.LocMemCache'}}
GOOGLE = 'https://lh3.googleusercontent.com/a/ACg8ocJ-first-picture=s256-c'
NEW_GOOGLE = 'https://lh3.googleusercontent.com/a/ACg8ocJ-second-picture=s256-c'


def a_photo():
    buffer = BytesIO()
    Image.new('RGB', (64, 64), (200, 40, 40)).save(buffer, 'JPEG')
    return SimpleUploadedFile('me.jpg', buffer.getvalue())


def sign_in(picture=GOOGLE, email='maya@gmail.com', sub='google-maya', client=None):
    """A sign in with Google, as the app makes it: the token is checked by Google (here, a fake answer)."""
    profile = {'provider_user_id': sub, 'email': email, 'name': 'Maya Lin', 'picture': picture}
    with patch('apps.authentication.views.verify_google_token', return_value=profile):
        return (client or APIClient()).post('/api/auth/social/', {'provider': 'google', 'token': 'fake'}, format='json')


class TheBigPictureTests(SimpleTestCase):
    def test_google_writes_the_size_at_the_end_and_it_becomes_256(self):
        for small, big in (
            ('https://lh3.googleusercontent.com/a/ACg8oc=s96-c', 'https://lh3.googleusercontent.com/a/ACg8oc=s256-c'),
            ('https://lh3.googleusercontent.com/a/ACg8oc=s64', 'https://lh3.googleusercontent.com/a/ACg8oc=s256-c'),
            ('https://lh3.googleusercontent.com/a/ACg8oc=s96-c-mo', 'https://lh3.googleusercontent.com/a/ACg8oc=s256-c'),
            ('https://lh3.googleusercontent.com/a/ACg8oc=s256-c', 'https://lh3.googleusercontent.com/a/ACg8oc=s256-c'),
        ):
            self.assertEqual(big_google_picture(small), big, small)
        self.assertEqual(GOOGLE_PICTURE_SIDE, 256)

    def test_an_address_with_no_size_or_that_is_not_google_is_left_alone(self):
        for address in (
            'https://lh3.googleusercontent.com/a/ACg8oc',
            'https://example.com/photo=s96-c',
            'https://images.unsplash.com/photo-1?w=150',
            '',
            None,
        ):
            self.assertEqual(big_google_picture(address), address)

    def test_a_real_token_gives_the_big_picture(self):
        answer = Mock(status_code=200)
        answer.json.return_value = {
            'aud': 'our-client-id', 'iss': 'https://accounts.google.com', 'email_verified': 'true',
            'sub': 'google-1', 'email': 'maya@gmail.com', 'name': 'Maya', 'picture': 'https://lh3.googleusercontent.com/a/ACg8oc=s96-c',
        }

        with override_settings(GOOGLE_CLIENT_IDS=['our-client-id']), patch(
                'apps.authentication.services.requests.get', return_value=answer):
            profile = verify_google_token('a-real-token')

        self.assertEqual(profile['picture'], 'https://lh3.googleusercontent.com/a/ACg8oc=s256-c')

    def test_a_google_account_with_no_picture_gives_none(self):
        answer = Mock(status_code=200)
        answer.json.return_value = {
            'aud': 'our-client-id', 'iss': 'accounts.google.com', 'email_verified': 'true',
            'sub': 'google-1', 'email': 'maya@gmail.com',
        }

        with override_settings(GOOGLE_CLIENT_IDS=['our-client-id']), patch(
                'apps.authentication.services.requests.get', return_value=answer):
            profile = verify_google_token('a-real-token')

        self.assertIsNone(profile['picture'])


class TheSignInTests(TestCase):
    def test_a_new_account_has_the_picture_of_google(self):
        res = sign_in()

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual(res.data['user']['avatar_url'], GOOGLE)
        self.assertEqual(User.objects.get(email='maya@gmail.com').avatar_url, GOOGLE)

    def test_an_account_made_with_an_email_has_the_picture_of_google_after_its_first_google_sign_in(self):
        maya = User.objects.create_user(
            email='maya@gmail.com', password='Password123!', display_name='Maya (email)', is_email_verified=True)
        self.assertIsNone(maya.avatar_url)

        res = sign_in()

        maya.refresh_from_db()
        self.assertEqual(maya.avatar_url, GOOGLE)
        self.assertEqual(res.data['user']['avatar_url'], GOOGLE)
        # It is the same account: nothing else changed.
        self.assertEqual(maya.display_name, 'Maya (email)')
        self.assertEqual(User.objects.count(), 1)

    def test_an_account_that_signed_in_before_the_picture_existed_gets_it_at_the_next_sign_in(self):
        maya = User.objects.create_user(
            email='maya@gmail.com', display_name='Maya', is_email_verified=True, avatar_url=None)
        SocialAccount.objects.create(user=maya, provider='google', provider_user_id='google-maya')

        res = sign_in()

        self.assertEqual(res.data['user']['avatar_url'], GOOGLE)
        maya.refresh_from_db()
        self.assertEqual(maya.avatar_url, GOOGLE)

    def test_a_new_picture_in_google_is_the_new_picture_at_the_next_sign_in(self):
        sign_in(GOOGLE)

        res = sign_in(NEW_GOOGLE)

        self.assertEqual(res.data['user']['avatar_url'], NEW_GOOGLE)
        self.assertEqual(User.objects.get(email='maya@gmail.com').avatar_url, NEW_GOOGLE)

    def test_the_same_picture_again_changes_nothing(self):
        sign_in(GOOGLE)
        maya = User.objects.get(email='maya@gmail.com')

        self.assertFalse(adopt_social_picture(maya, GOOGLE))
        res = sign_in(GOOGLE)

        self.assertEqual(res.data['user']['avatar_url'], GOOGLE)

    def test_a_google_account_with_no_picture_does_not_take_the_picture_away(self):
        sign_in(GOOGLE)

        res = sign_in(None)

        self.assertEqual(res.data['user']['avatar_url'], GOOGLE)
        self.assertEqual(User.objects.get(email='maya@gmail.com').avatar_url, GOOGLE)

    def test_something_that_is_not_a_web_address_is_not_kept(self):
        for bad in ('javascript:alert(1)', 'data:image/png;base64,AAAA', 'ftp://example.com/a.png', ''):
            User.objects.all().delete()
            res = sign_in(bad)

            self.assertEqual(res.status_code, status.HTTP_200_OK, bad)
            self.assertIsNone(res.data['user']['avatar_url'], bad)

    def test_an_address_that_is_too_long_is_not_kept_and_does_not_break_the_sign_in(self):
        too_long = 'https://lh3.googleusercontent.com/a/' + 'x' * PICTURE_ADDRESS_MAX

        res = sign_in(too_long)

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertIsNone(res.data['user']['avatar_url'])

    def test_an_address_of_more_than_200_characters_is_kept(self):
        # The column was 200 long (the Django default): a longer address of Google answered 500.
        long_address = 'https://lh3.googleusercontent.com/a/' + 'x' * 400 + '=s256-c'

        res = sign_in(long_address)

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual(res.data['user']['avatar_url'], long_address)

    def test_the_sign_in_in_dev_mode_has_the_picture_of_the_dev_user(self):
        with override_settings(DEBUG=True):
            res = APIClient().post(
                '/api/auth/social/', {'provider': 'google', 'token': 'dev-google-token:dev@42.fr'}, format='json')

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertTrue(res.data['user']['avatar_url'].startswith('https://'))


@override_settings(CACHES=MEMORY_CACHE)
class AnUploadedPhotoWinsTests(TestCase):
    def setUp(self):
        self.media = tempfile.mkdtemp()
        self.settings_override = override_settings(MEDIA_ROOT=self.media, CACHES=MEMORY_CACHE)
        self.settings_override.enable()
        cache.clear()
        self.maya = User.objects.create_user(
            email='maya@gmail.com', password='Password123!', display_name='Maya', is_email_verified=True)
        self.client_of_maya = APIClient()
        self.client_of_maya.force_authenticate(user=self.maya)
        res = self.client_of_maya.put('/api/users/me/avatar/', {'avatar': a_photo()}, format='multipart')
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.upload = res.data['avatar_url']

    def tearDown(self):
        self.settings_override.disable()
        shutil.rmtree(self.media, ignore_errors=True)

    def test_the_sign_in_keeps_the_photo_of_the_user(self):
        res = sign_in()

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertRegex(res.data['user']['avatar_url'], r'/media/avatars/[0-9a-f]{32}\.jpg$')
        self.maya.refresh_from_db()
        self.assertIsNone(self.maya.avatar_url)
        self.assertTrue(self.maya.avatar)

    def test_linking_google_keeps_it_too(self):
        res = sign_in(client=self.client_of_maya)

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.maya.refresh_from_db()
        self.assertIsNone(self.maya.avatar_url)
        self.assertEqual(avatar_address(self.maya, None), self.maya.avatar.url)

    def test_after_the_photo_is_removed_the_picture_of_google_comes_back_at_the_next_sign_in(self):
        sign_in()
        res = self.client_of_maya.delete('/api/users/me/avatar/')
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertIsNone(res.data['avatar_url'])

        again = sign_in()

        self.assertEqual(again.data['user']['avatar_url'], GOOGLE)


class LinkingGoogleTests(TestCase):
    def setUp(self):
        self.maya = User.objects.create_user(
            email='maya@42.fr', password='Password123!', display_name='Maya', is_email_verified=True)
        self.client_of_maya = APIClient()
        self.client_of_maya.force_authenticate(user=self.maya)

    def test_linking_gives_the_picture_of_google_to_a_user_who_has_none(self):
        res = sign_in(email='maya@gmail.com', client=self.client_of_maya)

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual(res.data['user']['avatar_url'], GOOGLE)
        self.maya.refresh_from_db()
        self.assertEqual(self.maya.avatar_url, GOOGLE)
        self.assertEqual(self.maya.email, 'maya@42.fr')

    def test_linking_an_account_that_is_linked_already_brings_its_new_picture(self):
        sign_in(email='maya@gmail.com', client=self.client_of_maya)

        res = sign_in(NEW_GOOGLE, email='maya@gmail.com', client=self.client_of_maya)

        self.assertEqual(res.data['user']['avatar_url'], NEW_GOOGLE)

    def test_the_account_of_somebody_else_does_not_change_the_picture(self):
        other = User.objects.create_user(
            email='other@gmail.com', display_name='Other', is_email_verified=True, avatar_url='https://example.com/o.png')
        SocialAccount.objects.create(user=other, provider='google', provider_user_id='google-other')

        res = sign_in(NEW_GOOGLE, email='other@gmail.com', sub='google-other', client=self.client_of_maya)

        self.assertEqual(res.status_code, status.HTTP_400_BAD_REQUEST)
        other.refresh_from_db()
        self.maya.refresh_from_db()
        self.assertEqual(other.avatar_url, 'https://example.com/o.png')
        self.assertIsNone(self.maya.avatar_url)


class TheProfileShowsItTests(TestCase):
    def test_the_profile_of_the_user_and_of_everybody_else_has_the_picture_of_google(self):
        sign_in()
        maya = User.objects.get(email='maya@gmail.com')
        bob = User.objects.create_user(
            email='bob@42.fr', password='Password123!', display_name='Bob', is_email_verified=True)
        mine, others = APIClient(), APIClient()
        mine.force_authenticate(user=maya)
        others.force_authenticate(user=bob)

        self.assertEqual(mine.get('/api/users/me/').data['avatar_url'], GOOGLE)
        self.assertEqual(others.get(f'/api/users/{maya.id}/').data['avatar_url'], GOOGLE)
        self.assertEqual(others.get('/api/users/search/', {'q': 'maya'}).data[0]['avatar_url'], GOOGLE)
