from urllib.parse import parse_qs

from channels.db import database_sync_to_async
from channels.middleware import BaseMiddleware
from django.contrib.auth.models import AnonymousUser
from rest_framework_simplejwt.authentication import JWTAuthentication
from rest_framework_simplejwt.exceptions import AuthenticationFailed, TokenError
from rest_framework_simplejwt.tokens import AccessToken

# The codes that a consumer uses when it refuses a connection (4000 to 4999 are free
# for an application). The app reads them: after 4401 it renews the login, after 4404
# it shows "not found".
CLOSE_UNAUTHORIZED = 4401
CLOSE_NOT_FOUND = 4404


@database_sync_to_async
def _user_of(validated_token):
    """The active user of a good token, or an AnonymousUser."""
    try:
        return JWTAuthentication().get_user(validated_token)
    except AuthenticationFailed:
        return AnonymousUser()


class JwtQueryAuthMiddleware(BaseMiddleware):
    """
    Logs a WebSocket user in with the access token of the REST API, written in the
    address: `ws://host/ws/events/<id>/?token=<access>`.

    A browser (and a phone app) cannot set a header on a WebSocket, so the token goes
    in the query string. The scope gets `scope['user']`: the user of a good access token,
    or an `AnonymousUser` (no token, a wrong one, an expired one, a refresh token, or
    the token of a user who is not active any more). The consumers refuse an
    anonymous user.
    """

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
            # `AccessToken` checks the signature, the end date and that it is an
            # access token (not a refresh token).
            validated = AccessToken(tokens[0])
        except TokenError:
            return AnonymousUser()
        return await _user_of(validated)
