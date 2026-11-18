from django.core.exceptions import ImproperlyConfigured

NOT_SECRETS = {
    'default-insecure-django-key-for-music-room-evaluation',
    'change-me-to-a-long-random-text',
}

MIN_SECRET_KEY_LENGTH = 32

NOT_SEED_PASSWORDS = {
    'change-me-to-a-demo-user-password',
    'change-me-to-a-demo-admin-password',
}

MIN_SEED_PASSWORD_LENGTH = 8


def flag(environ, name, default):
    value = environ.get(name)
    if value is None:
        return default
    return value.strip() == 'True'


def debug(environ):
    return flag(environ, 'DEBUG', False)


def secret_key(environ, is_debug):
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
    return [part.strip() for part in environ.get(name, '').split(',') if part.strip()]


def allowed_hosts(environ, is_debug):
    if environ.get('ALLOWED_HOSTS') is None:
        return ['*'] if is_debug else ['localhost', '127.0.0.1']
    return names(environ, 'ALLOWED_HOSTS')


def cors_allow_all(environ, is_debug):
    return flag(environ, 'CORS_ALLOW_ALL_ORIGINS', is_debug)


def db_password(environ, uses_sqlite):
    if uses_sqlite:
        return ''
    password = environ.get('DB_PASSWORD', '')
    if not password:
        raise ImproperlyConfigured(
            'DB_PASSWORD is missing: write it in .env (docker-compose.yml gives the same value '
            'to Postgres, see .env.example).')
    return password


def seed_password(environ, name):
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
