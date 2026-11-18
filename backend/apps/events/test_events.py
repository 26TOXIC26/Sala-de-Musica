from django.db import connection
from django.test import TestCase, TransactionTestCase
from django.test.utils import CaptureQueriesContext
from django.contrib.auth import get_user_model
from rest_framework.test import APIClient
from rest_framework import status
from apps.events.models import EventInvite, EventRoom, EventTrack, TrackVote
from apps.events.services import calculate_haversine_distance, cast_track_vote_atomic
from apps.users.models import Friendship

User = get_user_model()

class EventVotingTests(TestCase):
    def setUp(self):
        self.user1 = User.objects.create_user(email='u1@42.fr', password='Password123!', display_name='User One', is_email_verified=True)
        self.user2 = User.objects.create_user(email='u2@42.fr', password='Password123!', display_name='User Two', is_email_verified=True)
        self.client = APIClient()
        self.client.force_authenticate(user=self.user1)

        self.event = EventRoom.objects.create(
            title='Paris Venue Party',
            creator=self.user1,
            is_public=True,
            requires_geo_time_license=True,
            geo_latitude=48.8566,
            geo_longitude=2.3522,
            geo_radius_meters=100.0  # 100 meters
        )

        self.track = EventTrack.objects.create(
            event=self.event,
            track_id='12345',
            title='Get Lucky',
            artist='Daft Punk',
            score=0,
            added_by=self.user1
        )

    def test_haversine_calculation(self):
        # Distance between Eiffel Tower and Louvre Museum is approx 3,200 - 3,500 meters
        eiffel_lat, eiffel_lng = 48.8584, 2.2945
        louvre_lat, louvre_lng = 48.8606, 2.3376
        dist = calculate_haversine_distance(eiffel_lat, eiffel_lng, louvre_lat, louvre_lng)
        self.assertTrue(3000 < dist < 3600)

    def test_atomic_voting_and_toggle(self):
        # 1. First upvote -> score = 1
        track, my_vote = cast_track_vote_atomic(self.track.id, self.user1, 1)
        self.assertEqual(track.score, 1)
        self.assertEqual(my_vote, 1)

        # 2. Upvote again from same user -> toggles OFF -> score = 0
        track, my_vote = cast_track_vote_atomic(self.track.id, self.user1, 1)
        self.assertEqual(track.score, 0)
        self.assertEqual(my_vote, 0)

        # 3. Two different users upvote -> score = 2
        cast_track_vote_atomic(self.track.id, self.user1, 1)
        cast_track_vote_atomic(self.track.id, self.user2, 1)
        self.track.refresh_from_db()
        self.assertEqual(self.track.score, 2)

    def test_geofencing_rejection(self):
        vote_url = f'/api/events/{self.event.id}/tracks/{self.track.id}/vote/'

        # User is far outside the 100m perimeter (e.g. lat + 0.1 deg away)
        res = self.client.post(vote_url, {
            'value': 1,
            'latitude': 48.9566,
            'longitude': 2.3522
        })
        self.assertEqual(res.status_code, status.HTTP_403_FORBIDDEN)
        self.assertIn('outside the event perimeter', res.data['error'])

        # User is right at the venue coordinates
        res_ok = self.client.post(vote_url, {
            'value': 1,
            'latitude': 48.8566,
            'longitude': 2.3522
        })
        self.assertEqual(res_ok.status_code, status.HTTP_200_OK)

    def test_public_vs_private_event_visibility(self):
        # 1. User1 creates a private event
        priv_event = EventRoom.objects.create(
            title='Private VIP Room',
            creator=self.user1,
            is_public=False
        )

        # 2. User2 lists events -> private event is HIDDEN
        client2 = APIClient()
        client2.force_authenticate(user=self.user2)
        res = client2.get('/api/events/')
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        event_ids = [e['id'] for e in res.data]
        self.assertNotIn(str(priv_event.id), event_ids)

        # 3. User1 invites User2 (only a friend can be invited: gap G25)
        Friendship.objects.create(sender=self.user1, receiver=self.user2, status='ACCEPTED')
        invite_res = self.client.post(f'/api/events/{priv_event.id}/invite/', {'user_id': str(self.user2.id)})
        self.assertEqual(invite_res.status_code, status.HTTP_200_OK)

        # 4. User2 lists events again -> private event is NOW visible
        res_after = client2.get('/api/events/')
        event_ids_after = [e['id'] for e in res_after.data]
        self.assertIn(str(priv_event.id), event_ids_after)

    def test_song_suggestion_and_queue_ranking(self):
        # Simple public room without restrictions
        open_event = EventRoom.objects.create(
            title='Open Jukebox',
            creator=self.user1,
            is_public=True
        )

        # 1. Suggest Song 1
        res1 = self.client.post(f'/api/events/{open_event.id}/tracks/', {
            'track_id': 'song-1',
            'title': 'Around the World',
            'artist': 'Daft Punk',
            'duration_sec': 240
        })
        self.assertEqual(res1.status_code, status.HTTP_201_CREATED)
        track1_id = res1.data['id']

        # 2. Suggest duplicate song -> rejected
        res_dup = self.client.post(f'/api/events/{open_event.id}/tracks/', {
            'track_id': 'song-1',
            'title': 'Around the World',
            'artist': 'Daft Punk'
        })
        self.assertEqual(res_dup.status_code, status.HTTP_400_BAD_REQUEST)

        # 3. Suggest Song 2
        res2 = self.client.post(f'/api/events/{open_event.id}/tracks/', {
            'track_id': 'song-2',
            'title': 'One More Time',
            'artist': 'Daft Punk',
            'duration_sec': 320
        })
        self.assertEqual(res2.status_code, status.HTTP_201_CREATED)
        track2_id = res2.data['id']

        # 4. Upvote Song 2 so it ranks higher than Song 1
        self.client.post(f'/api/events/{open_event.id}/tracks/{track2_id}/vote/', {'value': 1})

        # 5. Fetch queue -> Song 2 must be first (score = 1), Song 1 second (score = 0)
        queue_res = self.client.get(f'/api/events/{open_event.id}/queue/')
        self.assertEqual(queue_res.status_code, status.HTTP_200_OK)
        self.assertEqual(queue_res.data[0]['id'], track2_id)
        self.assertEqual(queue_res.data[0]['score'], 1)
        self.assertEqual(queue_res.data[1]['id'], track1_id)
        self.assertEqual(queue_res.data[1]['score'], 0)

    def test_invite_only_license_voting(self):
        licensed_event = EventRoom.objects.create(
            title='Invite-Only Party',
            creator=self.user1,
            is_public=True,
            requires_invite_license=True
        )
        track = EventTrack.objects.create(
            event=licensed_event,
            track_id='inv-track',
            title='Licensed Track',
            artist='Artist',
            added_by=self.user1
        )

        client2 = APIClient()
        client2.force_authenticate(user=self.user2)

        # 1. Uninvited User2 tries to vote -> rejected
        res = client2.post(f'/api/events/{licensed_event.id}/tracks/{track.id}/vote/', {'value': 1})
        self.assertEqual(res.status_code, status.HTTP_403_FORBIDDEN)
        self.assertIn('invitation license', res.data['error'])

        # 2. Host invites User2 (only a friend can be invited: gap G25)
        Friendship.objects.create(sender=self.user1, receiver=self.user2, status='ACCEPTED')
        self.client.post(f'/api/events/{licensed_event.id}/invite/', {'user_id': str(self.user2.id)})

        # User2 has not accepted yet -> cannot vote
        res_pending = client2.post(f'/api/events/{licensed_event.id}/tracks/{track.id}/vote/', {'value': 1})
        self.assertEqual(res_pending.status_code, status.HTTP_403_FORBIDDEN)

        # User2 accepts invite
        accept_res = client2.post(f'/api/events/{licensed_event.id}/accept-invite/')
        self.assertEqual(accept_res.status_code, status.HTTP_200_OK)

        # 3. User2 votes successfully now
        res_ok = client2.post(f'/api/events/{licensed_event.id}/tracks/{track.id}/vote/', {'value': 1})
        self.assertEqual(res_ok.status_code, status.HTTP_200_OK)
        self.assertEqual(res_ok.data['new_score'], 1)

    def test_private_room_voting_requires_accept(self):
        priv_event = EventRoom.objects.create(
            title='Private Party',
            creator=self.user1,
            is_public=False
        )
        track = EventTrack.objects.create(
            event=priv_event,
            track_id='priv-1',
            title='Private Track',
            artist='Private Artist',
            added_by=self.user1
        )
        client2 = APIClient()
        client2.force_authenticate(user=self.user2)

        # 1. User2 not invited -> cannot vote (403)
        res = client2.post(f'/api/events/{priv_event.id}/tracks/{track.id}/vote/', {'value': 1})
        self.assertEqual(res.status_code, status.HTTP_403_FORBIDDEN)

        # 2. Host invites User2
        Friendship.objects.create(sender=self.user1, receiver=self.user2, status='ACCEPTED')
        self.client.post(f'/api/events/{priv_event.id}/invite/', {'user_id': str(self.user2.id)})

        # User2 is invited (can see the event) but has not accepted yet -> cannot vote (403)
        res_pending = client2.post(f'/api/events/{priv_event.id}/tracks/{track.id}/vote/', {'value': 1})
        self.assertEqual(res_pending.status_code, status.HTTP_403_FORBIDDEN)
        self.assertIn('accepting the invitation', res_pending.data['error'])

        # User2 accepts invite
        accept_res = client2.post(f'/api/events/{priv_event.id}/accept-invite/')
        self.assertEqual(accept_res.status_code, status.HTTP_200_OK)

        # User2 votes successfully now
        res_ok = client2.post(f'/api/events/{priv_event.id}/tracks/{track.id}/vote/', {'value': 1})
        self.assertEqual(res_ok.status_code, status.HTTP_200_OK)
        self.assertEqual(res_ok.data['new_score'], 1)

    def test_time_window_license_voting(self):
        from datetime import timedelta
        from django.utils import timezone

        now = timezone.now()
        expired_event = EventRoom.objects.create(
            title='Yesterday Party',
            creator=self.user1,
            is_public=True,
            requires_geo_time_license=True,
            time_window_start=now - timedelta(days=2),
            time_window_end=now - timedelta(days=1)
        )
        track = EventTrack.objects.create(
            event=expired_event,
            track_id='old-track',
            title='Old Song',
            artist='Old Artist',
            added_by=self.user1
        )

        # Voting outside allowed time window is blocked
        res = self.client.post(f'/api/events/{expired_event.id}/tracks/{track.id}/vote/', {'value': 1})
        self.assertEqual(res.status_code, status.HTTP_403_FORBIDDEN)
        self.assertIn('Voting is only permitted between', res.data['error'])


class ConcurrentVotingTests(TransactionTestCase):
    """
    Subject Warning: 'You should especially care about the management of competition problematics:
    for instance, if several people vote for different tracks or the same one in a playlist.'
    """
    def test_concurrent_multi_user_voting_race_condition_proof(self):
        import concurrent.futures
        from django.db import connection

        user_host = User.objects.create_user(email='host@42.fr', password='Password123!', display_name='Host', is_email_verified=True)
        test_event = EventRoom.objects.create(title='Concurrency Room', creator=user_host, is_public=True)
        concurrent_track = EventTrack.objects.create(
            event=test_event, track_id='conc-1', title='Harder Better Faster', artist='Daft Punk', added_by=user_host
        )

        # Create 10 distinct voters
        voters = [
            User.objects.create_user(email=f'voter{i}@42.fr', password='Password123!', display_name=f'Voter {i}', is_email_verified=True)
            for i in range(10)
        ]

        from django.db import connection, connections

        def cast_vote(voter):
            connection.close()
            try:
                cast_track_vote_atomic(concurrent_track.id, voter, 1)
            finally:
                connection.close()

        # Execute all 10 votes in parallel across worker threads
        with concurrent.futures.ThreadPoolExecutor(max_workers=5) as executor:
            list(executor.map(cast_vote, voters))

        connections.close_all()

        concurrent_track.refresh_from_db()
        # Assert exact algebraic sum without lost updates: 10 voters = score 10
        self.assertEqual(concurrent_track.score, 10)


class SuggestTrackVisibilityTests(TestCase):
    """Gap G5 (mini phase 4.2): a song can be suggested only into an event that the user
    can see, with the same rule (and the same sentence) as voting."""

    def setUp(self):
        self.host = User.objects.create_user(email='host@42.fr', password='Password123!', display_name='Host', is_email_verified=True)
        self.guest = User.objects.create_user(email='guest@42.fr', password='Password123!', display_name='Guest', is_email_verified=True)
        self.stranger = User.objects.create_user(email='stranger@42.fr', password='Password123!', display_name='Stranger', is_email_verified=True)
        self.private = EventRoom.objects.create(title='Private VIP Room', creator=self.host, is_public=False)
        EventInvite.objects.create(event=self.private, user=self.guest)
        self.public = EventRoom.objects.create(title='Open Jukebox', creator=self.host, is_public=True)

    def client_of(self, user=None):
        client = APIClient()
        if user is not None:
            client.force_authenticate(user=user)
        return client

    def suggest(self, user, event, track_id='song-1'):
        return self.client_of(user).post(f'/api/events/{event.id}/tracks/', {
            'track_id': track_id, 'title': 'Around the World', 'artist': 'Daft Punk', 'duration_sec': 240,
        })

    def test_a_stranger_cannot_suggest_into_a_private_event(self):
        res = self.suggest(self.stranger, self.private)

        self.assertEqual(res.status_code, status.HTTP_403_FORBIDDEN)
        self.assertEqual(res.data['error'], 'This event is private and you are not invited.')
        # Nothing was written.
        self.assertEqual(EventTrack.objects.filter(event=self.private).count(), 0)

    def test_nothing_is_sent_to_the_listeners_when_it_is_refused(self):
        from unittest import mock
        with mock.patch('apps.events.views.broadcast_queue_update') as broadcast:
            self.suggest(self.stranger, self.private)
        broadcast.assert_not_called()

    def test_the_host_and_an_invited_user_can_suggest_into_a_private_event(self):
        for user, track_id in ((self.host, 'song-1'), (self.guest, 'song-2')):
            res = self.suggest(user, self.private, track_id)
            self.assertEqual(res.status_code, status.HTTP_201_CREATED, user.email)
        self.assertEqual(EventTrack.objects.filter(event=self.private).count(), 2)

    def test_an_invitation_is_what_opens_it(self):
        self.assertEqual(self.suggest(self.stranger, self.private).status_code, status.HTTP_403_FORBIDDEN)
        EventInvite.objects.create(event=self.private, user=self.stranger)
        self.assertEqual(self.suggest(self.stranger, self.private).status_code, status.HTTP_201_CREATED)

    def test_anybody_can_suggest_into_a_public_event(self):
        res = self.suggest(self.stranger, self.public)
        self.assertEqual(res.status_code, status.HTTP_201_CREATED)

    def test_the_licence_is_for_votes_a_public_event_with_it_still_takes_suggestions(self):
        licensed = EventRoom.objects.create(title='Invite licence', creator=self.host, is_public=True, requires_invite_license=True)
        self.assertEqual(self.suggest(self.stranger, licensed).status_code, status.HTTP_201_CREATED)

    def test_suggesting_and_voting_say_the_same_thing_to_a_stranger(self):
        track = EventTrack.objects.create(event=self.private, track_id='song-9', title='Secret', artist='Nobody', added_by=self.host)
        vote = self.client_of(self.stranger).post(f'/api/events/{self.private.id}/tracks/{track.id}/vote/', {'value': 1})
        suggestion = self.suggest(self.stranger, self.private)

        self.assertEqual(vote.status_code, suggestion.status_code)
        self.assertEqual(vote.data['error'], suggestion.data['error'])

    def test_an_event_that_does_not_exist_is_404(self):
        res = self.client_of(self.stranger).post('/api/events/6a2f41a3-c0f3-4e8f-9d3a-1f4f2f8f2a11/tracks/', {
            'track_id': 'song-1', 'title': 'A', 'artist': 'B',
        })
        self.assertEqual(res.status_code, status.HTTP_404_NOT_FOUND)

    def test_no_login_is_401(self):
        res = self.client_of().post(f'/api/events/{self.public.id}/tracks/', {'track_id': 'song-1', 'title': 'A', 'artist': 'B'})
        self.assertEqual(res.status_code, status.HTTP_401_UNAUTHORIZED)

    def test_the_visibility_rule_is_the_same_for_the_list_and_the_suggestion(self):
        from apps.events.services import events_visible_to
        for user in (self.host, self.guest, self.stranger):
            seen_in_list = set(events_visible_to(user).values_list('id', flat=True))
            for event in (self.private, self.public):
                allowed = self.suggest(user, event, f'song-{user.id}-{event.id}').status_code == status.HTTP_201_CREATED
                self.assertEqual(allowed, event.id in seen_in_list, (user.email, event.title))


class SuggestTrackLongTextTests(TestCase):
    """Found in mini phase 4.17 (gap G24): a real Deezer preview address has about 270
    characters, and the column held 200, so suggesting any real song was a 500 error
    (`value too long for type character varying(200)`). The column holds 1000 now, and
    a text that is longer than a column is a 400, never a 500."""

    PREVIEW = (
        'https://cdnt-preview.dzcdn.net/api/1/1/d/6/b/0/d6bc80aadfa1d7625d59a6620f229371.mp3'
        '?hdnea=exp=1792970953~acl=/api/1/1/d/6/b/0/d6bc80aadfa1d7625d59a6620f229371.mp3*'
        '~data=user_id=0,application_id=42~hmac=91c3f1612308569f42b8207c3af4d3515167619c7ea7608920d2bc4f234cab9d'
    )
    COVER = 'https://cdn-images.dzcdn.net/images/cover/311bba0fc112d15f72c8b5a65f04ba3b/500x500-000000-80-0-0.jpg'

    def setUp(self):
        self.host = User.objects.create_user(email='host@42.fr', password='Password123!', display_name='Host', is_email_verified=True)
        self.event = EventRoom.objects.create(title='Open Jukebox', creator=self.host, is_public=True)
        self.client = APIClient()
        self.client.force_authenticate(user=self.host)

    def suggest(self, **changes):
        body = {'track_id': '67238732', 'title': 'Instant Crush', 'artist': 'Daft Punk',
                'album_art_url': self.COVER, 'preview_audio_url': self.PREVIEW, 'duration_sec': 337}
        body.update(changes)
        return self.client.post(f'/api/events/{self.event.id}/tracks/', body)

    def test_the_preview_address_of_a_real_song_is_longer_than_200_and_is_kept(self):
        self.assertGreater(len(self.PREVIEW), 200)

        res = self.suggest()

        self.assertEqual(res.status_code, status.HTTP_201_CREATED)
        self.assertEqual(res.data['preview_audio_url'], self.PREVIEW)
        queue = self.client.get(f'/api/events/{self.event.id}/queue/')
        self.assertEqual(queue.data[0]['preview_audio_url'], self.PREVIEW)
        self.assertEqual(queue.data[0]['album_art_url'], self.COVER)

    def test_an_address_of_1000_characters_is_kept_and_1001_is_a_400(self):
        long_address = 'https://example.com/' + 'a' * 980
        self.assertEqual(len(long_address), 1000)
        self.assertEqual(self.suggest(preview_audio_url=long_address).status_code, status.HTTP_201_CREATED)

        res = self.suggest(track_id='another', preview_audio_url=long_address + 'b')

        self.assertEqual(res.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn('preview_audio_url', res.data)
        self.assertEqual(EventTrack.objects.filter(event=self.event).count(), 1)

    def test_a_cover_of_1001_characters_is_a_400(self):
        res = self.suggest(album_art_url='https://example.com/' + 'a' * 981)

        self.assertEqual(res.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn('album_art_url', res.data)

    def test_a_title_or_an_artist_longer_than_the_column_is_a_400_not_a_500(self):
        for field in ('title', 'artist'):
            self.assertEqual(self.suggest(**{field: 'x' * 255}).status_code, status.HTTP_201_CREATED, field)
            EventTrack.objects.filter(event=self.event).delete()
            res = self.suggest(**{field: 'x' * 256})
            self.assertEqual(res.status_code, status.HTTP_400_BAD_REQUEST, field)
            self.assertIn(field, res.data)

    def test_a_track_id_longer_than_100_is_a_400(self):
        self.assertEqual(self.suggest(track_id='1' * 100).status_code, status.HTTP_201_CREATED)
        res = self.suggest(track_id='1' * 101)
        self.assertEqual(res.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn('track_id', res.data)

    def test_a_song_with_no_cover_and_no_preview_is_still_fine(self):
        res = self.client.post(f'/api/events/{self.event.id}/tracks/', {'track_id': '7', 'title': 'Plain', 'artist': 'Nobody'})
        self.assertEqual(res.status_code, status.HTTP_201_CREATED)


class EventTrackAddedByNameTests(TestCase):
    """Gap G10 (mini phase 5.3): the songs of an event said who added them only as an id
    (`added_by`), so the app could not write *Added by Alice*. They say `added_by_name` now."""

    def setUp(self):
        self.host = User.objects.create_user(email='host@42.fr', password='Password123!', display_name='Host', is_email_verified=True)
        self.guest = User.objects.create_user(email='guest@42.fr', password='Password123!', display_name='Guest Dancer', is_email_verified=True)
        self.event = EventRoom.objects.create(title='Open Jukebox', creator=self.host, is_public=True)
        EventTrack.objects.create(event=self.event, track_id='1', title='By host', artist='A', added_by=self.host, score=3)
        EventTrack.objects.create(event=self.event, track_id='2', title='By guest', artist='A', added_by=self.guest, score=2)
        EventTrack.objects.create(event=self.event, track_id='3', title='By nobody', artist='A', added_by=None, score=1)

    def client_of(self, user):
        client = APIClient()
        client.force_authenticate(user=user)
        return client

    def queue(self, user=None):
        return self.client_of(user or self.host).get(f'/api/events/{self.event.id}/queue/')

    def test_the_queue_says_who_added_each_song(self):
        names = {row['title']: row['added_by_name'] for row in self.queue().data}

        self.assertEqual(names, {'By host': 'Host', 'By guest': 'Guest Dancer', 'By nobody': None})

    def test_a_row_has_the_new_field_next_to_added_by(self):
        row = self.queue().data[0]

        self.assertEqual(
            set(row.keys()),
            {'id', 'track_id', 'title', 'artist', 'album_art_url', 'duration_sec', 'preview_audio_url',
             'score', 'added_by', 'added_by_name', 'added_at', 'my_vote'},
        )
        self.assertEqual(str(row['added_by']), str(self.host.id))

    def test_a_song_whose_account_is_gone_is_still_listed_with_a_null_name(self):
        self.guest.delete()

        rows = {row['title']: row for row in self.queue().data}

        self.assertEqual(len(rows), 3)
        self.assertIsNone(rows['By guest']['added_by'])
        self.assertIsNone(rows['By guest']['added_by_name'])

    def test_the_name_is_the_one_of_today(self):
        self.host.display_name = 'Host Renamed'
        self.host.save(update_fields=['display_name'])

        names = {row['title']: row['added_by_name'] for row in self.queue().data}

        self.assertEqual(names['By host'], 'Host Renamed')

    def test_the_answer_of_a_suggestion_has_the_name_of_who_suggested(self):
        res = self.client_of(self.guest).post(f'/api/events/{self.event.id}/tracks/', {'track_id': '9', 'title': 'New one', 'artist': 'B'})

        self.assertEqual(res.status_code, status.HTTP_201_CREATED)
        self.assertEqual(res.data['added_by_name'], 'Guest Dancer')

    def test_the_message_of_the_socket_has_the_names_in_plain_json(self):
        from apps.events.services import get_serialized_queue

        rows = get_serialized_queue(self.event.id)

        self.assertEqual({row['title']: row['added_by_name'] for row in rows}, {'By host': 'Host', 'By guest': 'Guest Dancer', 'By nobody': None})
        self.assertIsInstance(rows[0]['added_by'], str)

    def test_the_message_of_the_socket_is_one_query_whatever_the_number_of_songs(self):
        from apps.events.services import get_serialized_queue

        for number in range(10, 16):
            EventTrack.objects.create(event=self.event, track_id=str(number), title=f'More {number}', artist='A', added_by=self.guest)

        with self.assertNumQueries(1):
            get_serialized_queue(self.event.id)

    def test_a_song_more_costs_one_query_in_the_queue_and_it_is_the_vote_of_the_user_not_the_name(self):
        def count():
            with CaptureQueriesContext(connection) as queries:
                self.queue()
            return len(queries)

        before = count()
        for number in range(20, 23):
            EventTrack.objects.create(event=self.event, track_id=str(number), title=f'More {number}', artist='A', added_by=self.guest)

        # 3 songs more: 3 queries more (`my_vote` of each song, which was already so).
        self.assertEqual(count() - before, 3)


class OnlyTheHostChangesAnEventTests(TestCase):
    """Gap G1 (mini phase 5.17): anybody who could see an event could also change it and delete
    it (`PUT`, `PATCH`, `DELETE`). Now only the host (the creator) can: a guest and a stranger who
    sees a public event get a 403 with a sentence, and somebody who cannot see a private one still
    gets a 404 (the answer does not tell that it exists)."""

    CHANGE = 'Only the event host can change this event.'
    DELETE = 'Only the event host can delete this event.'

    def setUp(self):
        make = lambda name: User.objects.create_user(email=f'{name}@42.fr', password='Password123!', display_name=name.title(), is_email_verified=True)
        self.host, self.guest, self.stranger = make('host'), make('guest'), make('stranger')
        self.public = EventRoom.objects.create(title='Open Jukebox', description='Old words', creator=self.host, is_public=True)
        self.private = EventRoom.objects.create(title='Private VIP Room', creator=self.host, is_public=False)
        EventInvite.objects.create(event=self.private, user=self.guest)
        self.url = f'/api/events/{self.public.id}/'
        self.private_url = f'/api/events/{self.private.id}/'
        self.body = {'title': 'Renamed', 'description': 'New words', 'is_public': False}

    def client_of(self, user=None):
        client = APIClient()
        if user is not None:
            client.force_authenticate(user=user)
        return client

    def settings_of(self, event):
        event.refresh_from_db()
        return (event.title, event.description, event.is_public)

    # ---- the host

    def test_the_host_can_change_one_setting_with_patch(self):
        res = self.client_of(self.host).patch(self.url, {'title': 'Renamed'}, format='json')

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual(res.data['title'], 'Renamed')

    def test_the_host_can_change_everything_with_put(self):
        res = self.client_of(self.host).put(self.url, self.body, format='json')

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual(self.settings_of(self.public), ('Renamed', 'New words', False))

    def test_the_host_can_delete_the_event(self):
        res = self.client_of(self.host).delete(self.url)

        self.assertEqual(res.status_code, status.HTTP_204_NO_CONTENT)
        self.assertFalse(EventRoom.objects.filter(id=self.public.id).exists())

    # ---- the others

    def test_a_guest_and_a_stranger_cannot_change_a_public_event(self):
        before = self.settings_of(self.public)
        for user in (self.guest, self.stranger):
            for call, body in ((self.client_of(user).patch, {'title': 'Hacked'}), (self.client_of(user).put, self.body)):
                res = call(self.url, body, format='json')
                self.assertEqual(res.status_code, status.HTTP_403_FORBIDDEN, user.email)
                self.assertEqual(res.data['detail'], self.CHANGE, user.email)

        self.assertEqual(self.settings_of(self.public), before)

    def test_a_guest_and_a_stranger_cannot_delete_a_public_event(self):
        for user in (self.guest, self.stranger):
            res = self.client_of(user).delete(self.url)

            self.assertEqual(res.status_code, status.HTTP_403_FORBIDDEN, user.email)
            self.assertEqual(res.data['detail'], self.DELETE, user.email)

        self.assertTrue(EventRoom.objects.filter(id=self.public.id).exists())

    def test_the_songs_stay_when_a_delete_is_refused(self):
        EventTrack.objects.create(event=self.public, track_id='1', title='Song', artist='Artist', added_by=self.host, score=0)

        self.client_of(self.stranger).delete(self.url)

        self.assertEqual(self.public.tracks.count(), 1)

    def test_a_guest_of_a_private_event_is_refused_with_a_403_like_everybody_who_sees_it(self):
        client = self.client_of(self.guest)

        self.assertEqual(client.patch(self.private_url, {'title': 'Hacked'}, format='json').status_code, status.HTTP_403_FORBIDDEN)
        self.assertEqual(client.delete(self.private_url).status_code, status.HTTP_403_FORBIDDEN)
        self.assertTrue(EventRoom.objects.filter(id=self.private.id, title='Private VIP Room').exists())

    # ---- who cannot see it, and who is not logged in

    def test_somebody_who_cannot_see_a_private_event_still_gets_a_404(self):
        client = self.client_of(self.stranger)

        self.assertEqual(client.patch(self.private_url, {'title': 'Hacked'}, format='json').status_code, status.HTTP_404_NOT_FOUND)
        self.assertEqual(client.put(self.private_url, self.body, format='json').status_code, status.HTTP_404_NOT_FOUND)
        self.assertEqual(client.delete(self.private_url).status_code, status.HTTP_404_NOT_FOUND)

    def test_no_login_is_a_401(self):
        client = self.client_of()

        self.assertEqual(client.patch(self.url, {'title': 'Hacked'}, format='json').status_code, status.HTTP_401_UNAUTHORIZED)
        self.assertEqual(client.delete(self.url).status_code, status.HTTP_401_UNAUTHORIZED)

    def test_an_event_that_does_not_exist_is_a_404_for_the_host_too(self):
        url = '/api/events/00000000-0000-0000-0000-000000000000/'
        client = self.client_of(self.host)

        self.assertEqual(client.patch(url, {'title': 'x'}, format='json').status_code, status.HTTP_404_NOT_FOUND)
        self.assertEqual(client.delete(url).status_code, status.HTTP_404_NOT_FOUND)

    # ---- the rest does not change

    def test_everybody_who_can_see_it_can_still_read_it(self):
        for user in (self.host, self.guest, self.stranger):
            client = self.client_of(user)

            self.assertEqual(client.get(self.url).status_code, status.HTTP_200_OK, user.email)
            self.assertEqual(client.options(self.url).status_code, status.HTTP_200_OK, user.email)

    def test_the_list_and_the_queue_still_work_for_the_others(self):
        client = self.client_of(self.stranger)

        self.assertIn(str(self.public.id), [row['id'] for row in client.get('/api/events/').data])
        self.assertEqual(client.get(f'/api/events/{self.public.id}/queue/').status_code, status.HTTP_200_OK)

    def test_the_invite_keeps_its_own_sentence(self):
        res = self.client_of(self.guest).post(f'/api/events/{self.private.id}/invite/', {'user_id': str(self.stranger.id)}, format='json')

        self.assertEqual(res.status_code, status.HTTP_403_FORBIDDEN)
        self.assertEqual(res.data['error'], 'Only the event host can send invites.')

    def test_anybody_can_still_create_an_event_and_is_its_host(self):
        res = self.client_of(self.stranger).post('/api/events/', {'title': 'My own', 'is_public': True}, format='json')

        self.assertEqual(res.status_code, status.HTTP_201_CREATED)
        self.assertEqual(EventRoom.objects.get(id=res.data['id']).creator, self.stranger)
        self.assertEqual(self.client_of(self.stranger).patch(f"/api/events/{res.data['id']}/", {'title': 'Mine'}, format='json').status_code, status.HTTP_200_OK)


class OnlyFriendsAreInvitedTests(TestCase):
    """Only a friend of the host can be invited to an event (gap G25, the same rule as the playlists)."""

    def setUp(self):
        make = lambda name: User.objects.create_user(email=f'{name}@42.fr', password='Password123!', display_name=name.title(), is_email_verified=True)
        self.host, self.friend, self.stranger = make('host'), make('friend'), make('stranger')
        Friendship.objects.create(sender=self.friend, receiver=self.host, status='ACCEPTED')
        self.event = EventRoom.objects.create(title='Private', creator=self.host, is_public=False, requires_invite_license=True)
        self.client = APIClient()
        self.client.force_authenticate(user=self.host)

    def invite(self, user):
        return self.client.post(f'/api/events/{self.event.id}/invite/', {'user_id': str(user.id)}, format='json')

    def test_a_person_who_is_not_a_friend_cannot_be_invited(self):
        res = self.invite(self.stranger)

        self.assertEqual(res.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(res.data, {'error': 'You can only invite your friends.'})
        self.assertFalse(EventInvite.objects.filter(event=self.event, user=self.stranger).exists())

    def test_a_friend_is_invited(self):
        res = self.invite(self.friend)

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertTrue(EventInvite.objects.filter(event=self.event, user=self.friend).exists())


class InviteAddressTests(TestCase):
    """
    The answer to an invitation is at `accept-invite/` and `decline-invite/` (2026-11-18): the words of
    an address are joined by `-` in the whole API (`forgot-password/`, `shared-with-me/`). The old
    addresses with `_` are gone.
    """

    def setUp(self):
        self.host = User.objects.create_user(email='host-address@42.fr', password='Password123!',
                                             display_name='Host', is_email_verified=True)
        self.guest = User.objects.create_user(email='guest-address@42.fr', password='Password123!',
                                              display_name='Guest', is_email_verified=True)
        Friendship.objects.create(sender=self.host, receiver=self.guest, status='ACCEPTED')
        self.event = EventRoom.objects.create(title='Address Party', creator=self.host, is_public=False)
        EventInvite.objects.create(event=self.event, user=self.guest)
        self.client = APIClient()
        self.client.force_authenticate(user=self.guest)

    def test_accept_invite(self):
        res = self.client.post(f'/api/events/{self.event.id}/accept-invite/')

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertTrue(EventInvite.objects.get(event=self.event, user=self.guest).is_accepted)

    def test_decline_invite(self):
        res = self.client.post(f'/api/events/{self.event.id}/decline-invite/')

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertFalse(EventInvite.objects.filter(event=self.event, user=self.guest).exists())

    def test_the_old_addresses_are_gone(self):
        for old in ('accept_invite', 'decline_invite'):
            res = self.client.post(f'/api/events/{self.event.id}/{old}/')
            self.assertEqual(res.status_code, status.HTTP_404_NOT_FOUND, old)
        # Nothing changed: the invitation still waits.
        self.assertFalse(EventInvite.objects.get(event=self.event, user=self.guest).is_accepted)
