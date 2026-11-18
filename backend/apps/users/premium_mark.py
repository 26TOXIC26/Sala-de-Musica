"""
The public mark of a Premium account (bonus VI.3, *Free subscription vs. Paid subscription*).

Every place where the backend sends the name and the picture of a person also sends `is_premium` (or
`creator_is_premium`, `sender_is_premium`...): **only a yes or no**. The app draws the badge *Premium
account* and a ring of the primary color around the picture of that person, wherever the picture is
(the profile, the friends, the members of a playlist, the host of a room, the devices...). The name of the
offer (`plan`) stays in the profile of its owner only, and nothing about payment or limits is public.
"""
from drf_spectacular.types import OpenApiTypes
from drf_spectacular.utils import extend_schema_field
from rest_framework import serializers

from core import plans


@extend_schema_field(OpenApiTypes.BOOL)
class PremiumMarkField(serializers.Field):
    """
    `true` when a user is on the Premium offer, for an answer. It works on the user (`source='*'`, the
    default) or on a field that holds a user (`source='sender'`), like `AvatarAddressField`. It reads
    the column of the user that the serializer has loaded already: no query more.
    """

    def __init__(self, **kwargs):
        kwargs.setdefault('source', '*')
        kwargs['read_only'] = True
        kwargs.setdefault('help_text', '`true` when the account is on the Premium offer.')
        super().__init__(**kwargs)

    def to_representation(self, user):
        return plans.is_premium(user)
