"""
How settings.py reads the values that must be safe (mini phase 6.8, gaps G7 and C6).

Every key and password lives only in `.env` (the subject: no secret in git). These are plain
functions of the environment, so a test can try every case without starting Django again.
A missing or unsafe value stops the backend at once, with a sentence that says what to write
in `.env`.
"""
from django.core.exceptions import ImproperlyConfigured

#: Texts that are not secrets: the old default of settings.py and the text of .env.example.
NOT_SECRETS = {
    'default-insecure-django-key-for-music-room-evaluation',
    'change-me-to-a-long-random-text',
}

#: The shortest SECRET_KEY accepted when DEBUG is off.
MIN_SECRET_KEY_LENGTH = 32

#: The texts of .env.example for the demo passwords: they are not secrets, so they are refused.
NOT_SEED_PASSWORDS = {
    'change-me-to-a-demo-user-password',
    'change-me-to-a-demo-admin-password',
}

#: The shortest password that `make backend-seed` gives to a demo account.
MIN_SEED_PASSWORD_LENGTH = 8


def flag(environ, name, default):
    """A True/False value: exactly `True` turns it on; missing gives [default]."""
    value = environ.get(name)
    if value is None:
        return default
    return value.strip() == 'True'


def debug(environ):
    """DEBUG is off unless .env says `DEBUG=True` (local development)."""
    return flag(environ, 'DEBUG', False)


def secret_key(environ, is_debug):
    """SECRET_KEY must be in .env. With DEBUG off it must also be long and not an example text."""
    key = environ.get('SECRET_KEY', '').strip()
    if not key:
        raise ImproperlyConfigured(
            'SECRET_KEY is missing: write a long random text in .env (see .env.example).')
    if not is_debug and (key in NOT_SECRETS or len(key) < MIN_SECRET_KEY_LENGTH):
        raise ImproperlyConfigured(
            'SECRET_KEY is an example text or too short: with DEBUG=False write a long random '
            f'text (at least {MIN_SECRET_KEY_LENGTH} characters) in .env.')
    return key


def names(environ, name):
    """A list written with commas (`a,b`), without spaces and empty parts."""
    return [part.strip() for part in environ.get(name, '').split(',') if part.strip()]


def allowed_hosts(environ, is_debug):
    """ALLOWED_HOSTS from .env; without it, any host in DEBUG and only this computer otherwise."""
    if environ.get('ALLOWED_HOSTS') is None:
        return ['*'] if is_debug else ['localhost', '127.0.0.1']
    return names(environ, 'ALLOWED_HOSTS')


def cors_allow_all(environ, is_debug):
    """Any web page may call the API in DEBUG (the Flutter web app on any port); otherwise only
    the pages of CORS_ALLOWED_ORIGINS, unless .env says CORS_ALLOW_ALL_ORIGINS=True."""
    return flag(environ, 'CORS_ALLOW_ALL_ORIGINS', is_debug)


def db_password(environ, uses_sqlite):
    """The password of Postgres, only from .env (docker-compose.yml reads the same value)."""
    if uses_sqlite:
        return ''
    password = environ.get('DB_PASSWORD', '')
    if not password:
        raise ImproperlyConfigured(
            'DB_PASSWORD is missing: write it in .env (docker-compose.yml gives the same value '
            'to Postgres, see .env.example).')
    return password


def seed_password(environ, name):
    """The password of a demo account made by `make backend-seed` (SEED_USER_PASSWORD for alice
    and bob, SEED_ADMIN_PASSWORD for the admin): only from .env, never written in the code.
    It must be there, at least 8 characters, and not the example text of .env.example."""
    password = environ.get(name, '').strip()
    if not password:
        raise ImproperlyConfigured(
            f'{name} is missing: write it in .env (`make env` makes one; `make backend-seed` adds '
            'it to an older .env).')
    if password in NOT_SEED_PASSWORDS or len(password) < MIN_SEED_PASSWORD_LENGTH:
        raise ImproperlyConfigured(
            f'{name} is an example text or too short: write a password of at least '
            f'{MIN_SEED_PASSWORD_LENGTH} characters in .env.')
    return password
