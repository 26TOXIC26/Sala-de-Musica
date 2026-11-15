import requests


class MusicServiceUnavailable(Exception):
    """Deezer could not be reached, or it answered an error (gap G22)."""


class MusicService:
    """
    Music Provider Proxy (Deezer API).
    Provides search, metadata, and 30s audio preview URLs without needing a paid SDK.
    """
    DEEZER_SEARCH_URL = "https://api.deezer.com/search"

    @classmethod
    def search_tracks(cls, query: str, limit: int = 20):
        """
        The songs of Deezer for [query]. Raises `MusicServiceUnavailable` when Deezer cannot be
        reached (5 seconds) or answers an error: before, that was an empty list, and the app said
        *No songs found* while Deezer was down (gap G22).
        """
        if not query:
            return []

        try:
            response = requests.get(
                cls.DEEZER_SEARCH_URL,
                params={'q': query, 'limit': limit},
                timeout=5
            )
            data = response.json() if response.status_code == 200 else None
        except (requests.RequestException, ValueError) as error:
            raise MusicServiceUnavailable() from error
        # Deezer tells some problems (a quota, a bad call) with a 200 and an `error`.
        if not isinstance(data, dict) or 'error' in data:
            raise MusicServiceUnavailable()

        results = []
        for item in data.get('data', []):
            results.append({
                'track_id': str(item.get('id')),
                'title': item.get('title'),
                'artist': item.get('artist', {}).get('name', 'Unknown Artist'),
                'album': item.get('album', {}).get('title', ''),
                'album_art_url': item.get('album', {}).get('cover_medium', ''),
                'duration_sec': item.get('duration', 0),
                'preview_audio_url': item.get('preview', '')
            })
        return results

    @classmethod
    def get_track_preview(cls, track_id: str):
        if not track_id or not str(track_id).isdigit():
            return None
        try:
            response = requests.get(f"https://api.deezer.com/track/{track_id}", timeout=5)
            if response.status_code == 200:
                data = response.json()
                if isinstance(data, dict) and not data.get('error'):
                    return data.get('preview')
        except Exception:
            pass
        return None
