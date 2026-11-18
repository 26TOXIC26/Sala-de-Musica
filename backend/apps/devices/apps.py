from django.apps import AppConfig

class DevicesConfig(AppConfig):
    name = 'apps.devices'

    def ready(self):
        from . import signals  # noqa: F401
