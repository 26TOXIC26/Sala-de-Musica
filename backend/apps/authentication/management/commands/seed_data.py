from django.core.management.base import BaseCommand
from django.contrib.auth import get_user_model
from apps.events.models import EventRoom, EventTrack
from apps.playlists.models import Playlist, PlaylistTrack, PlaylistMember
from apps.users.models import Friendship

User = get_user_model()

class Command(BaseCommand):
    help = 'Seeds database with realistic demo data for evaluation and testing'

    def handle(self, *args, **options):
        self.stdout.write('Seeding initial database data...')

        # 1. Create Superuser / Admin
        admin, _ = User.objects.get_or_create(
            email='admin@musicroom.local',
            defaults={
                'display_name': 'MusicRoom Admin',
                'is_staff': True,
                'is_superuser': True,
                'is_email_verified': True,
            }
        )
        admin.set_password('AdminPassword123!')
        admin.save()

        # 2. Create Demo Users
        alice, _ = User.objects.get_or_create(
            email='alice@42.fr',
            defaults={
                'display_name': 'Alice Wonder',
                'is_email_verified': True,
                'public_bio': 'Electronic & Synthwave lover from Paris',
                'friends_only_bio': 'Call me on Signal: +33612345678',
                'private_notes': 'Secret VIP Spotify playlist playlist_xyz',
                'music_preferences': ['Electronic', 'Synthwave', 'French Touch']
            }
        )
        alice.set_password('Password123!')
        alice.save()

        bob, _ = User.objects.get_or_create(
            email='bob@42.fr',
            defaults={
                'display_name': 'Bob Dylan',
                'is_email_verified': True,
                'public_bio': 'Rock, Indie and Jazz enthusiast',
                'friends_only_bio': 'Playing bass at weekend jams',
                'private_notes': 'Must practice Autumn Leaves chords',
                'music_preferences': ['Rock', 'Jazz', 'Blues']
            }
        )
        bob.set_password('Password123!')
        bob.save()

        # 3. Create Friendship between Alice and Bob
        Friendship.objects.get_or_create(
            sender=alice,
            receiver=bob,
            defaults={'status': 'ACCEPTED'}
        )

        # 4. Create Service 1: Demo Event Room (Live Music Voting)
        event, _ = EventRoom.objects.get_or_create(
            title='42 School Rooftop Party',
            defaults={
                'description': 'Live collaborative queue for the weekend party at 42!',
                'creator': alice,
                'is_public': True,
                'requires_invite_license': False,
                'requires_geo_time_license': False,
                'geo_latitude': 48.8966,  # 42 Paris latitude
                'geo_longitude': 2.3184,  # 42 Paris longitude
                'geo_radius_meters': 300.0,
            }
        )

        # Add initial tracks to the event
        sample_tracks = [
            {
                'track_id': '3135556',
                'title': 'Harder, Better, Faster, Stronger',
                'artist': 'Daft Punk',
                'album_art_url': 'https://e-cdns-images.dzcdn.net/images/cover/2e018122cb56986277102d2041a592c8/250x250-000000-80-0-0.jpg',
                'preview_audio_url': 'https://cdnt-preview.dzcdn.net/api/1/1/6/a/2/0/6a2c0a5670afe821e08fc5154909534a.mp3?hdnea=exp=1794697359~acl=/api/1/1/6/a/2/0/6a2c0a5670afe821e08fc5154909534a.mp3*~data=user_id=0,application_id=42~hmac=cf9606d14d1ae901e2f7230974bc84e32bfa81eecbd95ec3bd7d87f6ebd4c85c',
                'duration_sec': 224,
                'score': 15
            },
            {
                'track_id': '1109731',
                'title': 'One More Time',
                'artist': 'Daft Punk',
                'album_art_url': 'https://e-cdns-images.dzcdn.net/images/cover/2e018122cb56986277102d2041a592c8/250x250-000000-80-0-0.jpg',
                'preview_audio_url': 'https://cdnt-preview.dzcdn.net/api/1/1/f/8/c/0/f8c5dc3837912dba37c9a1ab3170cc3f.mp3?hdnea=exp=1794697364~acl=/api/1/1/f/8/c/0/f8c5dc3837912dba37c9a1ab3170cc3f.mp3*~data=user_id=0,application_id=42~hmac=fb7e0d83cf33bc37c2fd54c12108fc4e986b347d7dbcc8b69f5b99cea8aa1611',
                'duration_sec': 320,
                'score': 12
            },
            {
                'track_id': '657515',
                'title': 'Around the World',
                'artist': 'Daft Punk',
                'album_art_url': 'https://e-cdns-images.dzcdn.net/images/cover/6c65b9319e78dd63ba76935baef1a0bc/250x250-000000-80-0-0.jpg',
                'preview_audio_url': 'https://cdnt-preview.dzcdn.net/api/1/1/a/4/7/0/a47dbed01e6d9b0ac4e39a134f745ca2.mp3?hdnea=exp=1794697372~acl=/api/1/1/a/4/7/0/a47dbed01e6d9b0ac4e39a134f745ca2.mp3*~data=user_id=0,application_id=42~hmac=12ef2d19502f4983530485875f2fc4d8ec137e5c295dbd15553a4b923d82df4d',
                'duration_sec': 429,
                'score': 7
            }
        ]

        for item in sample_tracks:
            EventTrack.objects.get_or_create(
                event=event,
                track_id=item['track_id'],
                defaults={
                    'title': item['title'],
                    'artist': item['artist'],
                    'album_art_url': item['album_art_url'],
                    'preview_audio_url': item.get('preview_audio_url'),
                    'duration_sec': item['duration_sec'],
                    'score': item['score'],
                    'added_by': alice
                }
            )

        # 5. Create Service 2: Demo Collaborative Playlist
        playlist, _ = Playlist.objects.get_or_create(
            title='Late Night Coding Radio',
            defaults={
                'description': 'Real-time collaborative playlist for coding sessions',
                'creator': bob,
                'is_public': True,
                'requires_license': False,
                'version': 1,
            }
        )

        PlaylistMember.objects.get_or_create(
            playlist=playlist,
            user=bob,
            defaults={'role': 'OWNER'}
        )
        PlaylistMember.objects.get_or_create(
            playlist=playlist,
            user=alice,
            defaults={'role': 'EDITOR'}
        )

        # Add tracks with fractional indexing
        playlist_tracks = [
            {'track_id': '101', 'title': 'Resonance', 'artist': 'HOME', 'position': 1000.0},
            {'track_id': '102', 'title': 'Midnight City', 'artist': 'M83', 'position': 2000.0},
            {'track_id': '103', 'title': 'Strobe', 'artist': 'deadmau5', 'position': 3000.0},
        ]

        for item in playlist_tracks:
            PlaylistTrack.objects.get_or_create(
                playlist=playlist,
                track_id=item['track_id'],
                defaults={
                    'title': item['title'],
                    'artist': item['artist'],
                    'duration_sec': 240,
                    'position': item['position'],
                    'added_by': bob
                }
            )

        self.stdout.write(self.style.SUCCESS(
            'Database successfully seeded!\n'
            'Admin: admin@musicroom.local / AdminPassword123!\n'
            'Alice: alice@42.fr / Password123!\n'
            'Bob: bob@42.fr / Password123!'
        ))
