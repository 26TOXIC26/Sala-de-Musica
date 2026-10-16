from rest_framework import serializers

class TrackResultSerializer(serializers.Serializer):
    track_id = serializers.CharField()
    title = serializers.CharField()
    artist = serializers.CharField()
    album = serializers.CharField()
    album_art_url = serializers.URLField()
    duration_sec = serializers.IntegerField()
    preview_audio_url = serializers.URLField(allow_blank=True)
