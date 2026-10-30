"""
The profile photo (mini phase 8.1): `PUT users/me/avatar/` and `DELETE users/me/avatar/`, the picture
that the backend keeps, and the address of that picture in every answer.
"""
import os
import shutil
import tempfile
from io import BytesIO

from django.contrib.auth import get_user_model
from django.core.cache import cache
from django.core.files.uploadedfile import SimpleUploadedFile
from django.db import transaction
from django.test import TestCase, override_settings
from PIL import Image
from rest_framework import status
from rest_framework.test import APIClient

from apps.users.avatars import AVATAR_MAX_BYTES

User = get_user_model()

URL = '/api/users/me/avatar/'
MEMORY_CACHE = {'default': {'BACKEND': 'django.core.cache.backends.locmem.LocMemCache'}}


def picture(size=(800, 600), color=(200, 30, 30), kind='JPEG', mode='RGB', name='me.jpg', **save_options):
    """A picture as an uploaded file."""
    buffer = BytesIO()
    Image.new(mode, size, color).save(buffer, kind, **save_options)
    return SimpleUploadedFile(name, buffer.getvalue(), content_type='image/jpeg')


def open_file(path):
    with open(path, 'rb') as handle:
        image = Image.open(BytesIO(handle.read()))
        image.load()
        return image


class PhotoTestCase(TestCase):
    """A folder of its own for the pictures: a test never writes in the real one."""

    def setUp(self):
        self.media = tempfile.mkdtemp()
        self.settings_override = override_settings(MEDIA_ROOT=self.media, CACHES=MEMORY_CACHE)
        self.settings_override.enable()
        cache.clear()  # the memory cache of this test, not the Redis of the running backend
        self.client = APIClient()
        self.alice = User.objects.create_user(
            email='alice@42.fr', password='Password123!', display_name='Alice', is_email_verified=True)
        self.client.force_authenticate(user=self.alice)

    def tearDown(self):
        self.settings_override.disable()
        shutil.rmtree(self.media, ignore_errors=True)

    def upload(self, upload=None, client=None, **extra):
        return (client or self.client).put(URL, {'avatar': upload or picture()}, format='multipart', **extra)

    def files(self):
        folder = os.path.join(self.media, 'avatars')
        return sorted(os.listdir(folder)) if os.path.isdir(folder) else []


class UploadTests(PhotoTestCase):
    def test_the_answer_is_the_profile_with_the_full_address_of_the_picture(self):
        res = self.upload()
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual(res.data['id'], str(self.alice.id))
        self.assertEqual(res.data['display_name'], 'Alice')
        self.assertRegex(res.data['avatar_url'], r'^http://testserver/media/avatars/[0-9a-f]{32}\.jpg$')
        self.alice.refresh_from_db()
        self.assertTrue(self.alice.avatar)
        self.assertIsNone(self.alice.avatar_url)
        self.assertEqual(self.client.get('/api/users/me/').data['avatar_url'], res.data['avatar_url'])

    def test_the_file_is_sent_at_that_address_for_a_year(self):
        address = self.upload().data['avatar_url']
        res = APIClient().get(address.replace('http://testserver', ''))  # no login needed: a phone loads it
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual(res['Content-Type'], 'image/jpeg')
        self.assertIn('max-age=31536000', res['Cache-Control'])
        self.assertIn('immutable', res['Cache-Control'])
        kept = Image.open(BytesIO(b''.join(res.streaming_content)))
        self.assertEqual((kept.format, kept.size), ('JPEG', (512, 512)))

    def test_the_picture_is_a_centered_square_of_512_at_most(self):
        for size, expected in (((800, 600), 512), ((600, 800), 512), ((100, 60), 60), ((60, 100), 60), ((512, 512), 512)):
            self.upload(picture(size=size))
            self.alice.refresh_from_db()
            kept = open_file(self.alice.avatar.path)
            self.assertEqual(kept.size, (expected, expected), size)

    def test_the_square_is_cut_from_the_middle(self):
        wide = Image.new('RGB', (200, 100), (255, 0, 0))
        wide.paste((0, 255, 0), (0, 0, 50, 100))  # the left quarter is green
        wide.paste((0, 0, 255), (150, 0, 200, 100))  # the right quarter is blue
        buffer = BytesIO()
        wide.save(buffer, 'PNG')
        self.upload(SimpleUploadedFile('wide.png', buffer.getvalue()))
        self.alice.refresh_from_db()
        kept = open_file(self.alice.avatar.path).convert('RGB')
        self.assertEqual(kept.size, (100, 100))
        # The square is the middle 100 pixels (x from 50 to 150): all red, no green and no blue.
        for point in ((2, 2), (97, 2), (50, 50), (2, 97), (97, 97)):
            red, green, blue = kept.getpixel(point)
            self.assertTrue(red > 200 and green < 60 and blue < 60, point)

    def test_the_exif_goes_away_and_the_turn_is_done(self):
        # A phone held on its side saves 300 x 200 pixels and writes the turn in the EXIF (6: turn it
        # a quarter to the right). Raw, left to right: red, green, blue.
        raw = Image.new('RGB', (300, 200), (0, 255, 0))
        raw.paste((255, 0, 0), (0, 0, 100, 200))
        raw.paste((0, 0, 255), (200, 0, 300, 200))
        exif = Image.Exif()
        exif[0x0112] = 6
        exif[0x010F] = 'A Phone Maker'
        buffer = BytesIO()
        raw.save(buffer, 'JPEG', exif=exif, quality=100)
        res = self.upload(SimpleUploadedFile('me.jpg', buffer.getvalue()))
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.alice.refresh_from_db()
        kept = open_file(self.alice.avatar.path)
        self.assertEqual(dict(kept.getexif()), {})
        # Turned for real: the red is now on top and the blue at the bottom (the square is the middle 200
        # of the 300 pixels, so a quarter of it is red, half green and a quarter blue, from top to bottom).
        self.assertEqual(kept.size, (200, 200))
        top, middle, bottom, left = (kept.getpixel(point) for point in ((100, 10), (100, 100), (100, 190), (10, 100)))
        self.assertTrue(top[0] > 200 and top[1] < 60, top)
        self.assertTrue(middle[1] > 200 and middle[0] < 60, middle)
        self.assertTrue(bottom[2] > 200 and bottom[1] < 60, bottom)
        self.assertTrue(left[1] > 200 and left[0] < 60, left)

    def test_a_see_through_picture_stays_a_png(self):
        res = self.upload(picture(size=(40, 40), color=(0, 0, 0, 0), kind='PNG', mode='RGBA', name='me.png'))
        self.assertRegex(res.data['avatar_url'], r'\.png$')
        self.alice.refresh_from_db()
        self.assertEqual(open_file(self.alice.avatar.path).mode, 'RGBA')

    def test_png_gif_and_webp_are_accepted(self):
        for kind, name in (('PNG', 'me.png'), ('GIF', 'me.gif'), ('WEBP', 'me.webp')):
            res = self.upload(picture(size=(64, 64), kind=kind, name=name))
            self.assertEqual(res.status_code, status.HTTP_200_OK, kind)
            self.assertRegex(res.data['avatar_url'], r'\.jpg$', kind)

    def test_a_new_picture_replaces_the_old_file(self):
        first = self.upload().data['avatar_url']
        self.assertEqual(len(self.files()), 1)
        second = self.upload(picture(color=(0, 0, 255))).data['avatar_url']
        self.assertNotEqual(first, second)  # a phone keeps a picture by its address: it must be new
        self.assertEqual(len(self.files()), 1)
        self.assertTrue(second.endswith(self.files()[0]))

    def test_it_replaces_a_web_address(self):
        self.alice.avatar_url = 'https://example.com/old.jpg'
        self.alice.save()
        res = self.upload()
        self.assertTrue(res.data['avatar_url'].startswith('http://testserver/media/'))
        self.alice.refresh_from_db()
        self.assertIsNone(self.alice.avatar_url)

    def test_the_address_is_the_host_that_the_caller_used(self):
        self.upload()
        for host in ('10.0.2.2:8000', '192.168.1.20:8000', 'localhost:8000'):
            with override_settings(ALLOWED_HOSTS=['*']):
                res = self.client.get('/api/users/me/', HTTP_HOST=host)
            self.assertRegex(res.data['avatar_url'], rf'^http://{host}/media/avatars/', host)


class RefusalTests(PhotoTestCase):
    def test_it_needs_a_login(self):
        res = self.upload(client=APIClient())
        self.assertEqual(res.status_code, status.HTTP_401_UNAUTHORIZED)
        self.assertEqual(APIClient().delete(URL).status_code, status.HTTP_401_UNAUTHORIZED)

    def test_a_file_that_is_not_a_picture_is_refused_and_the_old_picture_stays(self):
        kept = self.upload().data['avatar_url']
        for name, content in (
            ('me.jpg', b'this is a text, not a picture'),
            ('me.png', b''),
            ('me.svg', b'<svg xmlns="http://www.w3.org/2000/svg"><script>alert(1)</script></svg>'),
            ('me.jpg', b'\xff\xd8\xff\xe0 broken'),
        ):
            res = self.upload(SimpleUploadedFile(name, content))
            self.assertEqual(res.status_code, status.HTTP_400_BAD_REQUEST, name)
            self.assertIn('avatar', res.data, name)
        self.assertEqual(self.client.get('/api/users/me/').data['avatar_url'], kept)
        self.assertEqual(len(self.files()), 1)

    def test_the_sentence_says_what_to_do(self):
        res = self.upload(SimpleUploadedFile('me.jpg', b'text'))
        self.assertEqual(res.data['avatar'][0], 'This file is not a picture. Use a JPEG, PNG, WebP or GIF.')

    def test_a_picture_in_another_format_is_refused(self):
        for kind, name in (('BMP', 'me.bmp'), ('TIFF', 'me.tif')):
            res = self.upload(picture(size=(20, 20), kind=kind, name=name))
            self.assertEqual(res.status_code, status.HTTP_400_BAD_REQUEST, kind)
        self.assertEqual(self.files(), [])

    def test_a_file_over_5_mb_is_refused(self):
        res = self.upload(SimpleUploadedFile('me.jpg', b'0' * (AVATAR_MAX_BYTES + 1)))
        self.assertEqual(res.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(res.data['avatar'][0], 'The picture is too big. The most is 5 MB.')

    def test_a_body_that_says_it_is_huge_is_refused_before_it_is_read(self):
        res = self.client.put(
            URL, data=b'--x--', content_type='multipart/form-data; boundary=x', CONTENT_LENGTH=str(50 * 1024 * 1024))
        self.assertEqual(res.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(res.data['avatar'][0], 'The picture is too big. The most is 5 MB.')

    def test_a_picture_with_too_many_pixels_is_refused(self):
        # 6000 x 6000 pixels of one gray is a small file (a few KB) that is 36 million pixels.
        res = self.upload(picture(size=(6000, 6000), color=128, kind='PNG', mode='L', name='huge.png'))
        self.assertEqual(res.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn('too large', res.data['avatar'][0])

    def test_no_file_is_a_400_with_a_sentence(self):
        res = self.client.put(URL, {}, format='multipart')
        self.assertEqual(res.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn('avatar', res.data)

    def test_a_body_that_is_not_a_form_is_refused(self):
        res = self.client.put(URL, {'avatar': 'x'}, format='json')
        self.assertEqual(res.status_code, status.HTTP_415_UNSUPPORTED_MEDIA_TYPE)

    def test_there_is_no_way_out_of_the_folder_of_the_pictures(self):
        self.upload()
        for path in ('/media/../settings.py', '/media/%2e%2e/%2e%2e/manage.py', '/media/avatars/nothing.jpg'):
            self.assertIn(APIClient().get(path).status_code, (400, 404), path)

    def test_a_length_that_is_not_a_number_is_a_400(self):
        res = self.client.put(
            URL, data=b'--x--', content_type='multipart/form-data; boundary=x', CONTENT_LENGTH='12abc')
        self.assertEqual(res.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(res.data['avatar'][0], 'The upload has a wrong length.')

    def test_only_the_names_that_the_upload_makes_are_sent(self):
        # Mini phase 8.8: /media/ sends `avatars/<32 hex>.jpg|png` and nothing else.
        address = self.upload().data['avatar_url']
        name = address.rsplit('/', 1)[-1]
        for other_name, content in (('notes.txt', b'secret'), ('page.html', b'<script>x</script>')):
            with open(os.path.join(self.media, other_name), 'wb') as handle:
                handle.write(content)
            with open(os.path.join(self.media, 'avatars', other_name), 'wb') as handle:
                handle.write(content)
        stem = name.split('.')[0]
        with open(os.path.join(self.media, 'avatars', stem + '.gif'), 'wb') as handle:
            handle.write(b'GIF89a')
        anonymous = APIClient()
        self.assertEqual(anonymous.get('/media/avatars/' + name).status_code, status.HTTP_200_OK)
        for path in ('/media/notes.txt', '/media/page.html', '/media/avatars/notes.txt', '/media/avatars/page.html',
                     f'/media/avatars/{stem}.gif', '/media/avatars/', '/media/', f'/media/avatars/{stem.upper()}.jpg',
                     f'/media/avatars/x{name}', f'/media/avatars/{name}/'):
            self.assertEqual(anonymous.get(path).status_code, status.HTTP_404_NOT_FOUND, path)

    def test_twenty_uploads_an_hour_at_most(self):
        for n in range(20):
            self.assertEqual(self.upload(picture(size=(16, 16))).status_code, status.HTTP_200_OK, n)
        res = self.upload(picture(size=(16, 16)))
        self.assertEqual(res.status_code, status.HTTP_429_TOO_MANY_REQUESTS)
        self.assertIn('Retry-After', res)


class RemoveTests(PhotoTestCase):
    def test_delete_removes_the_file_and_the_picture(self):
        self.upload()
        res = self.client.delete(URL)
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertIsNone(res.data['avatar_url'])
        self.assertEqual(res.data['display_name'], 'Alice')
        self.assertEqual(self.files(), [])
        self.alice.refresh_from_db()
        self.assertFalse(self.alice.avatar)

    def test_delete_also_removes_a_web_address(self):
        self.alice.avatar_url = 'https://example.com/old.jpg'
        self.alice.save()
        res = self.client.delete(URL)
        self.assertIsNone(res.data['avatar_url'])
        self.alice.refresh_from_db()
        self.assertIsNone(self.alice.avatar_url)

    def test_delete_with_no_picture_is_fine(self):
        res = self.client.delete(URL)
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertIsNone(res.data['avatar_url'])

    def test_a_web_address_does_not_replace_the_upload(self):
        # `avatar_url` is read-only since mini phase 8.8: only the upload and DELETE change the picture.
        address = self.upload().data['avatar_url']
        res = self.client.patch('/api/users/me/', {'avatar_url': 'https://example.com/new.jpg'}, format='json')
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual(res.data['avatar_url'], address)
        self.assertEqual(len(self.files()), 1)

    def test_no_address_does_not_remove_the_upload(self):
        address = self.upload().data['avatar_url']
        res = self.client.patch('/api/users/me/', {'avatar_url': None}, format='json')
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual(res.data['avatar_url'], address)
        self.assertEqual(len(self.files()), 1)

    def test_a_client_that_sends_back_the_address_of_the_upload_changes_nothing(self):
        address = self.upload().data['avatar_url']
        res = self.client.patch('/api/users/me/', {'avatar_url': address, 'display_name': 'Alice 2'}, format='json')
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual(res.data['avatar_url'], address)
        self.assertEqual(res.data['display_name'], 'Alice 2')
        self.assertEqual(len(self.files()), 1)

    def test_the_photo_is_deleted_with_the_user(self):
        # Mini phase 8.8: without this the file stayed, and anybody who had its address could still load it.
        address = self.upload().data['avatar_url']
        self.assertEqual(len(self.files()), 1)
        with self.captureOnCommitCallbacks(execute=True):
            self.alice.delete()
        self.assertEqual(self.files(), [])
        self.assertEqual(APIClient().get(address.replace('http://testserver', '')).status_code, status.HTTP_404_NOT_FOUND)

    def test_a_deletion_that_is_undone_keeps_the_photo(self):
        self.upload()
        with self.captureOnCommitCallbacks(execute=True):
            try:
                with transaction.atomic():
                    self.alice.delete()
                    raise RuntimeError('undo')
            except RuntimeError:
                pass
        self.assertEqual(len(self.files()), 1)
        self.assertTrue(User.objects.filter(email='alice@42.fr').exists())

    def test_a_user_with_no_photo_is_deleted_as_before(self):
        bob = User.objects.create_user(email='bob@42.fr', password='Password123!', display_name='Bob')
        with self.captureOnCommitCallbacks(execute=True):
            bob.delete()
        self.assertFalse(User.objects.filter(email='bob@42.fr').exists())

    def test_the_admin_cannot_put_a_photo(self):
        # Mini phase 8.8: a photo comes only through the upload, which checks it and draws it again.
        admin = User.objects.create_superuser(email='admin@42.fr', password='Password123!', display_name='Admin')
        self.client.force_login(admin)
        page = self.client.get(f'/admin/authentication/user/{self.alice.id}/change/')
        self.assertEqual(page.status_code, status.HTTP_200_OK)
        self.assertNotIn('type="file"', page.content.decode())

    def test_a_change_of_the_name_keeps_the_picture(self):
        address = self.upload().data['avatar_url']
        res = self.client.patch('/api/users/me/', {'display_name': 'Alice 3'}, format='json')
        self.assertEqual(res.data['avatar_url'], address)
        self.assertEqual(len(self.files()), 1)
