"""
The actions of the app that make **no call of their own** to the API, and that the app writes in the log
with `POST /api/logs/` (subject V.6: *any action on the mobile application must generate logs on the
back-end*, with the platform, the device and the version of the app).

Every other action of the user (a vote, a move in a playlist, a friend request...) is already a call of
the API, and `core.middleware.AuditLoggingMiddleware` logs every call. These are the ones that stay on
the phone: the player plays the 30-second previews itself, and the look and the address of the server
are settings of the phone.
"""

#: The name of each action and what it means (the API docs show this list).
CLIENT_ACTIONS = {
    'app.open': 'The app was opened (or the page was loaded again in a browser).',
    'player.play': 'The user started a song (a song of a playlist, of the search or of the home page).',
    'player.pause': 'The user paused the song.',
    'player.resume': 'The user played the paused song again.',
    'player.next': 'The user skipped to the next song of the queue.',
    'player.previous': 'The user went back to the song before (or to the start of the song).',
    'player.seek': 'The user moved inside the song.',
    'player.stop': 'The user stopped a song that was still loading.',
    'settings.theme': 'The user changed the look of the app (light, dark, or the one of the device).',
    'settings.server': 'The user saved another address of the server.',
}

#: The longest detail of an action (the song, the new look...).
DETAIL_MAX_LENGTH = 200
