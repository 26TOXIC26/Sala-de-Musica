import requests

class MusicService:
    """
    Music Provider Proxy (Deezer API).
    Provides search, metadata, and 30s audio preview URLs without needing a paid SDK.
    """
    DEEZER_SEARCH_URL = "https://api.deezer.com/search"

    @classmethod
    def search_tracks(cls, query: str, limit: int = 20):
        if not query:
            return []

        try:
            response = requests.get(
                cls.DEEZER_SEARCH_URL,
                params={'q': query, 'limit': limit},
                timeout=5
            )
            if response.status_code == 200:
                data = response.json()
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
        except requests.RequestException:
            pass

        return []
