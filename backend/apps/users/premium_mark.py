from drf_spectacular.types import OpenApiTypes
from drf_spectacular.utils import extend_schema_field
from rest_framework import serializers

from core import plans


@extend_schema_field(OpenApiTypes.BOOL)
class PremiumMarkField(serializers.Field):
    def __init__(self, **kwargs):
        kwargs.setdefault('source', '*')
        kwargs['read_only'] = True
        kwargs.setdefault('help_text', '`true` when the account is on the Premium offer.')
        super().__init__(**kwargs)

    def to_representation(self, user):
        return plans.is_premium(user)
