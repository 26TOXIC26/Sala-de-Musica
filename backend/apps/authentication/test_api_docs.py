import os

from django.contrib.auth import get_user_model
from django.core.cache import cache
from django.core.management import call_command
from django.test import TestCase, override_settings
from rest_framework.test import APIClient

User = get_user_model()

MEMORY_CACHE = {'default': {'BACKEND': 'django.core.cache.backends.locmem.LocMemCache'}}


def schema():
    return APIClient().get('/api/schema/', {'format': 'json'}).json()


def answer_fields(docs, answer):
    name = answer['content']['application/json']['schema']['$ref'].split('/')[-1]
    return set(docs['components']['schemas'][name]['properties'])


class ApiDocsTests(TestCase):
    def test_the_docs_are_made_without_an_error_or_a_warning(self):
        call_command('spectacular', '--validate', '--fail-on-warn', '--file', os.devnull)

    def test_every_call_says_what_it_answers(self):
        missing = []
        for address, methods in schema()['paths'].items():
            for method, operation in methods.items():
                answers = operation['responses']
                good = [code for code in answers if code.startswith('2')]
                if '204' in good:
                    continue
                if not any('content' in answers[code] for code in good):
                    missing.append(f'{method.upper()} {address}')
        self.assertEqual(missing, [])

    def test_every_address_follows_the_same_logic(self):
        wrong = []
        for address in schema()['paths']:
            for part in address.strip('/').split('/'):
                if part.startswith('{'):
                    good = part.endswith('_id}') and part == part.lower()
                else:
                    good = part == part.lower() and '_' not in part
                if not good:
                    wrong.append(f'{address} ({part})')
        self.assertEqual(wrong, [])

    def test_the_websockets_are_documented_with_the_api(self):
        import re

        from core.routing import websocket_urlpatterns
        from core.ws_auth import CLOSE_NOT_FOUND, CLOSE_UNAUTHORIZED

        description = schema()['info']['description']
        for route in websocket_urlpatterns:
            address = re.sub(r'\(\?P<(\w+)>[^)]*\)', r'{\1}', route.pattern.regex.pattern).strip('^$')
            self.assertIn(f'`{address}', description)
        for message in ('PLAYBACK', 'QUEUE_UPDATED', 'PLAYLIST_SYNCED', 'COMMAND', 'STATE', 'REVOKED',
                        'REMOVED', '"ping"', '"pong"', '"sync"', '"state"'):
            self.assertIn(message, description)
        self.assertIn(str(CLOSE_UNAUTHORIZED), description)
        self.assertIn(str(CLOSE_NOT_FOUND), description)
        self.assertEqual(APIClient().get('/api/docs/').status_code, 200)

    @override_settings(CACHES=MEMORY_CACHE)
    def test_the_answer_of_log_in_is_the_one_of_the_docs(self):
        cache.clear()
        User.objects.create_user(email='docs@42.fr', password='Password123!',
                                 display_name='Docs', is_email_verified=True)
        docs = schema()
        documented = answer_fields(docs, docs['paths']['/api/auth/login/']['post']['responses']['200'])

        answer = APIClient().post('/api/auth/login/', {'email': 'docs@42.fr', 'password': 'Password123!'},
                                  format='json')

        self.assertEqual(answer.status_code, 200)
        self.assertEqual(set(answer.json()), documented)
        self.assertEqual(documented, {'tokens', 'user'})

    @override_settings(CACHES=MEMORY_CACHE)
    def test_the_answer_of_register_is_the_one_of_the_docs(self):
        cache.clear()
        docs = schema()
        documented = answer_fields(docs, docs['paths']['/api/auth/register/']['post']['responses']['201'])

        answer = APIClient().post('/api/auth/register/', {
            'email': 'new-docs@42.fr', 'password': 'Password123!', 'display_name': 'New Docs',
        }, format='json')

        self.assertEqual(answer.status_code, 201)
        self.assertEqual(set(answer.json()), documented)
        self.assertEqual(documented, {'message', 'user', 'wait_token'})

    @override_settings(CACHES=MEMORY_CACHE)
    def test_the_answers_of_the_wait_for_the_link_are_the_ones_of_the_docs(self):
        cache.clear()
        docs = schema()
        status_call = docs['paths']['/api/auth/verification-status/']['post']['responses']['200']
        documented = answer_fields(docs, status_call)
        self.assertEqual(documented, {'verified', 'message', 'tokens', 'user'})

        client = APIClient()
        wait_token = client.post('/api/auth/register/', {
            'email': 'wait-docs@42.fr', 'password': 'Password123!', 'display_name': 'Wait Docs',
        }, format='json').json()['wait_token']
        waiting = client.post('/api/auth/verification-status/', {'wait_token': wait_token}, format='json').json()
        self.assertEqual(set(waiting), {'verified'})

        User.objects.filter(email='wait-docs@42.fr').update(is_email_verified=True)
        verified = client.post('/api/auth/verification-status/', {'wait_token': wait_token}, format='json').json()
        self.assertEqual(set(verified), documented)

        link = docs['paths']['/api/auth/verify-email/']['get']['responses']
        self.assertIn('text/html', link['200']['content'])
        self.assertIn('text/html', link['400']['content'])
