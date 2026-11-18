import uuid
from io import BytesIO

from django.core.files.base import ContentFile
from django.core.files.storage import default_storage
from drf_spectacular.utils import extend_schema_field
from PIL import Image, ImageOps
from rest_framework import serializers

AVATAR_MAX_BYTES = 5 * 1024 * 1024
AVATAR_SIDE = 512
AVATAR_MAX_PIXELS = 25_000_000
AVATAR_FORMATS = {'JPEG', 'PNG', 'WEBP', 'GIF'}

NOT_A_PICTURE = 'This file is not a picture. Use a JPEG, PNG, WebP or GIF.'
TOO_BIG = 'The picture is too big. The most is 5 MB.'
TOO_MANY_PIXELS = 'The picture is too large. Use one of 5000 x 5000 pixels or less.'


def prepare_avatar(upload):
    if upload.size > AVATAR_MAX_BYTES:
        raise serializers.ValidationError(TOO_BIG)
    try:
        picture = Image.open(upload)
        kind = picture.format
        width, height = picture.size
    except Exception:
        raise serializers.ValidationError(NOT_A_PICTURE)
    if kind not in AVATAR_FORMATS:
        raise serializers.ValidationError(NOT_A_PICTURE)
    if width * height > AVATAR_MAX_PIXELS:
        raise serializers.ValidationError(TOO_MANY_PIXELS)
    try:
        picture = ImageOps.exif_transpose(picture)
        picture.load()
    except Exception:
        raise serializers.ValidationError(NOT_A_PICTURE)

    has_alpha = picture.mode in ('RGBA', 'LA', 'PA') or (picture.mode == 'P' and 'transparency' in picture.info)
    picture = picture.convert('RGBA' if has_alpha else 'RGB')
    side = min(picture.size)
    left = (picture.width - side) // 2
    top = (picture.height - side) // 2
    picture = picture.crop((left, top, left + side, top + side))
    if side > AVATAR_SIDE:
        picture = picture.resize((AVATAR_SIDE, AVATAR_SIDE), Image.Resampling.LANCZOS)

    out = BytesIO()
    if has_alpha:
        picture.save(out, 'PNG', optimize=True)
        extension = 'png'
    else:
        picture.save(out, 'JPEG', quality=88, optimize=True)
        extension = 'jpg'
    return ContentFile(out.getvalue(), name=f'{uuid.uuid4().hex}.{extension}')


def avatar_address(user, request=None):
    if user.avatar:
        path = user.avatar.url
        return request.build_absolute_uri(path) if request is not None else path
    return user.avatar_url or None


def delete_avatar_file(name):
    if name:
        default_storage.delete(name)


@extend_schema_field({'type': 'string', 'format': 'uri', 'nullable': True})
class AvatarAddressField(serializers.Field):
    def __init__(self, **kwargs):
        kwargs.setdefault('source', '*')
        kwargs['read_only'] = True
        super().__init__(**kwargs)

    def to_representation(self, user):
        return avatar_address(user, self.context.get('request'))
