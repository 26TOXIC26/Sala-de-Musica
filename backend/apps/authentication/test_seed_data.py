"""
The demo accounts of `make backend-seed`: their passwords come only from .env, never from the
code (the subject: no credential in git).

`SEED_USER_PASSWORD` is the password of alice and bob, `SEED_ADMIN_PASSWORD` the one of the admin.
The command stops before it writes anything when one of them is missing or unsafe, and it never
prints them.
"""
import os
from io import StringIO
from pathlib import Path
from unittest import mock

from django.contrib.auth import get_user_model
from django.core.exceptions import ImproperlyConfigured
from django.core.management import call_command
from django.core.management.base import CommandError
from django.test import SimpleTestCase, TestCase

from core import env_checks

User = get_user_model()

USER_PASSWORD = 'a-demo-password-for-alice-and-bob'
ADMIN_PASSWORD = 'a-demo-password-for-the-admin'
GOOD_ENV = {'SEED_USER_PASSWORD': USER_PASSWORD, 'SEED_ADMIN_PASSWORD': ADMIN_PASSWORD}


class SeedPasswordTests(SimpleTestCase):
    def test_a_missing_or_blank_password_is_refused_and_named(self):
        for environ in ({}, {'SEED_USER_PASSWORD': ''}, {'SEED_USER_PASSWORD': '   '}):
            with self.assertRaisesMessage(ImproperlyConfigured, 'SEED_USER_PASSWORD is missing'):
                env_checks.seed_password(environ, 'SEED_USER_PASSWORD')

    def test_a_short_password_is_refused(self):
        with self.assertRaisesMessage(ImproperlyConfigured, 'example text or too short'):
            env_checks.seed_password({'SEED_ADMIN_PASSWORD': 'short'}, 'SEED_ADMIN_PASSWORD')
        self.assertEqual(
            env_checks.seed_password({'SEED_ADMIN_PASSWORD': '8 chars!'}, 'SEED_ADMIN_PASSWORD'),
            '8 chars!')

    def test_the_example_texts_of_env_example_are_refused(self):
        for text in env_checks.NOT_SEED_PASSWORDS:
            with self.assertRaisesMessage(ImproperlyConfigured, 'example text or too short'):
                env_checks.seed_password({'SEED_USER_PASSWORD': text}, 'SEED_USER_PASSWORD')

    def test_a_good_password_is_given_without_the_spaces_around_it(self):
        self.assertEqual(
            env_checks.seed_password({'SEED_USER_PASSWORD': f'  {USER_PASSWORD} '}, 'SEED_USER_PASSWORD'),
            USER_PASSWORD)


class SeedCommandTests(TestCase):
    def run_seed(self, environ):
        """Runs the command with exactly this environment for the two seed variables."""
        with mock.patch.dict(os.environ, environ):
            for name in ('SEED_USER_PASSWORD', 'SEED_ADMIN_PASSWORD'):
                if name not in environ:
                    os.environ.pop(name, None)
            out = StringIO()
            call_command('seed_data', stdout=out)
            return out.getvalue()

    def test_the_accounts_get_the_passwords_of_the_environment(self):
        self.run_seed(GOOD_ENV)

        alice = User.objects.get(email='alice@42.fr')
        bob = User.objects.get(email='bob@42.fr')
        admin = User.objects.get(email='admin@musicroom.local')
        self.assertTrue(alice.check_password(USER_PASSWORD))
        self.assertTrue(bob.check_password(USER_PASSWORD))
        self.assertTrue(admin.check_password(ADMIN_PASSWORD))
        # The old passwords of the code are gone.
        self.assertFalse(alice.check_password('Password123!'))
        self.assertFalse(admin.check_password('AdminPassword123!'))
        self.assertTrue(admin.is_staff and admin.is_superuser)

    def test_the_demo_accounts_are_premium_so_nothing_of_the_mandatory_part_is_behind_the_offer(self):
        self.run_seed(GOOD_ENV)

        for email in ('alice@42.fr', 'bob@42.fr', 'admin@musicroom.local'):
            self.assertEqual(User.objects.get(email=email).plan, 'PREMIUM', email)

    def test_running_the_seed_again_makes_the_demo_accounts_premium_again(self):
        self.run_seed(GOOD_ENV)
        User.objects.filter(email='alice@42.fr').update(plan='FREE')

        self.run_seed(GOOD_ENV)

        self.assertEqual(User.objects.get(email='alice@42.fr').plan, 'PREMIUM')

    def test_the_passwords_are_not_printed(self):
        output = self.run_seed(GOOD_ENV)

        self.assertNotIn(USER_PASSWORD, output)
        self.assertNotIn(ADMIN_PASSWORD, output)
        self.assertIn('SEED_USER_PASSWORD', output)
        self.assertIn('alice@42.fr', output)

    def test_running_it_again_with_new_passwords_changes_them(self):
        self.run_seed(GOOD_ENV)
        self.run_seed({'SEED_USER_PASSWORD': 'another-demo-password', 'SEED_ADMIN_PASSWORD': ADMIN_PASSWORD})

        alice = User.objects.get(email='alice@42.fr')
        self.assertTrue(alice.check_password('another-demo-password'))
        self.assertFalse(alice.check_password(USER_PASSWORD))

    def test_without_the_passwords_the_command_stops_and_writes_nothing(self):
        for environ in (
            {},
            {'SEED_USER_PASSWORD': USER_PASSWORD},
            {'SEED_ADMIN_PASSWORD': ADMIN_PASSWORD},
            {'SEED_USER_PASSWORD': 'short', 'SEED_ADMIN_PASSWORD': ADMIN_PASSWORD},
        ):
            with self.assertRaises(CommandError, msg=str(environ)):
                self.run_seed(environ)
            self.assertEqual(User.objects.count(), 0, environ)

    def test_the_code_of_the_command_has_no_password(self):
        source = (Path(__file__).parent / 'management' / 'commands' / 'seed_data.py').read_text()

        self.assertNotIn('Password123', source)
        self.assertNotIn("set_password('", source)
        self.assertNotIn('set_password("', source)
