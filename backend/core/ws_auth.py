from urllib.parse import parse_qs

from channels.db import database_sync_to_async
from channels.middleware import BaseMiddleware
from django.contrib.auth.models import AnonymousUser
from rest_framework_simplejwt.authentication import JWTAuthentication
from rest_framework_simplejwt.exceptions import AuthenticationFailed, TokenError
from rest_framework_simplejwt.tokens import AccessToken

CLOSE_UNAUTHORIZED = 4401
CLOSE_NOT_FOUND = 4404


@database_sync_to_async
def _user_of(validated_token):
    try:
        return JWTAuthentication().get_user(validated_token)
    except AuthenticationFailed:
        return AnonymousUser()


class JwtQueryAuthMiddleware(BaseMiddleware):
    async def __call__(self, scope, receive, send):
        scope = dict(scope)
        scope['user'] = await self._find_user(scope)
        return await super().__call__(scope, receive, send)

    async def _find_user(self, scope):
        query = parse_qs(scope.get('query_string', b'').decode('utf-8', 'ignore'))
        tokens = query.get('token')
        if not tokens:
            return AnonymousUser()
        try:
            validated = AccessToken(tokens[0])
        except TokenError:
            return AnonymousUser()
        return await _user_of(validated)
