from django.apps import AppConfig

class DevicesConfig(AppConfig):
    # The models have their own UUID ids: no default id field is needed.
    name = 'apps.devices'

    def ready(self):
        # The delegations end with the friendship (signals.py).
        from . import signals  # noqa: F401
