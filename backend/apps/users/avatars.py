"""
The profile photo (mini phases 8.1 and 8.2).

- `prepare_avatar` checks the file that a user sends and draws it again: a square of 512 pixels at
  most, with no EXIF (the place where a photo was taken, the model of the phone...). The file that
  the user sent is never kept as it is.
- `avatar_address` gives the address of the picture of a user, and `AvatarAddressField` puts it in
  an answer.
- `delete_avatar_file` deletes the file of an uploaded picture that is not used any more.
"""
import uuid
from io import BytesIO

from django.core.files.base import ContentFile
from django.core.files.storage import default_storage
from drf_spectacular.utils import extend_schema_field
from PIL import Image, ImageOps
from rest_framework import serializers

AVATAR_MAX_BYTES = 5 * 1024 * 1024
AVATAR_SIDE = 512
# A picture of 5000 x 5000 pixels. A bigger one is refused before it is decoded: a small file can
# hold a picture of a billion pixels, and decoding it would fill the memory of the backend.
AVATAR_MAX_PIXELS = 25_000_000
AVATAR_FORMATS = {'JPEG', 'PNG', 'WEBP', 'GIF'}

NOT_A_PICTURE = 'This file is not a picture. Use a JPEG, PNG, WebP or GIF.'
TOO_BIG = 'The picture is too big. The most is 5 MB.'
TOO_MANY_PIXELS = 'The picture is too large. Use one of 5000 x 5000 pixels or less.'


def prepare_avatar(upload):
    """Checks [upload] (the file that the user sent) and gives the picture to keep, as a file with a
    new name: a square of 512 pixels at most, centered, with no EXIF. A picture with a see-through
    part stays a PNG; any other one is a JPEG. Raises a 400 (`ValidationError`) with a sentence for
    the user when the file is too big or is not a picture."""
    if upload.size > AVATAR_MAX_BYTES:
        raise serializers.ValidationError(TOO_BIG)
    try:
        picture = Image.open(upload)
        kind = picture.format
        width, height = picture.size
    except Exception:  # Pillow raises many kinds of errors for a file that it cannot read.
        raise serializers.ValidationError(NOT_A_PICTURE)
    if kind not in AVATAR_FORMATS:
        raise serializers.ValidationError(NOT_A_PICTURE)
    if width * height > AVATAR_MAX_PIXELS:
        raise serializers.ValidationError(TOO_MANY_PIXELS)
    try:
        # A phone saves a photo as it is held and writes the turn in the EXIF: turn it for real.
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
    # The name is new and random: nobody can guess the address of a picture, and a new picture
    # never has the address of the old one (the phones keep a picture by its address).
    return ContentFile(out.getvalue(), name=f'{uuid.uuid4().hex}.{extension}')


def avatar_address(user, request=None):
    """The address of the picture of [user], or `None` when there is none.

    A picture that the user uploaded wins over the web address (`avatar_url`: the picture of the
    Google account, read again at every sign in with Google, see `adopt_social_picture`; no client can write it
    since mini phase 8.8). The address of an upload is built with the host that [request] used (`localhost`,
    `10.0.2.2` in the Android emulator, or the IP of the computer), so the picture can be loaded by
    the device that asks, whatever it used to reach the backend. Without a [request] it is only the
    path (`/media/avatars/x.jpg`): an answer that is built that way is a bug (the tests check it)."""
    if user.avatar:
        path = user.avatar.url
        return request.build_absolute_uri(path) if request is not None else path
    return user.avatar_url or None


def delete_avatar_file(name):
    """Deletes the file of an uploaded picture that is not used any more. [name] is the `user.avatar.name`
    that the user had before; it can be empty (the user had no upload). The caller saves the user first:
    if the save fails, the user still has their picture."""
    if name:
        default_storage.delete(name)


@extend_schema_field({'type': 'string', 'format': 'uri', 'nullable': True})
class AvatarAddressField(serializers.Field):
    """The address of the picture of a user (see `avatar_address`), for an answer. It works on the
    user (`source='*'`, the default) or on a field that holds a user (`source='sender'`). It needs
    the request in the context of the serializer: a view that builds a serializer by hand passes
    `context={'request': request}`."""

    def __init__(self, **kwargs):
        kwargs.setdefault('source', '*')
        kwargs['read_only'] = True
        super().__init__(**kwargs)

    def to_representation(self, user):
        return avatar_address(user, self.context.get('request'))
