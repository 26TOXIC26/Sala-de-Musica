from django.apps import AppConfig

class UsersConfig(AppConfig):
    default_auto_field = 'django.db.models.BigAutoField'
    name = 'apps.users'

    def ready(self):
        # The photo of a user is deleted with the user (mini phase 8.8).
        from . import signals
        signals.connect()
