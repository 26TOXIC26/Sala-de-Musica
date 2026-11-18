"""
The clock of a room (`apps/events/playback.py`): everybody in a room hears the same song at the same
moment, the room starts and ends with its time window, the songs follow the votes, and the list starts
again from the top when every song played. The time is given to `advance` (`at`), so no test waits.
"""
import json
from datetime import datetime, timedelta, timezone as dt_timezone
from unittest.mock import patch

from django.contrib.auth import get_user_model
from django.test import TestCase
from rest_framework import status
from rest_framework.test import APIClient

from apps.authentication.test_api_docs import schema
from apps.events import playback
from apps.events.models import EventInvite, EventRoom, EventTrack

User = get_user_model()

DAY = datetime(2026, 11, 20, tzinfo=dt_timezone.utc)


def at(hours, minutes=0, seconds=0.0):
    return DAY + timedelta(hours=hours, minutes=minutes, seconds=seconds)


def make_user(name):
    return User.objects.create_user(
        email=f'{name}@42.fr', password='Password123!', display_name=name.title(), is_email_verified=True)


class ClockTestCase(TestCase):
    """A room from 5 PM to 7 PM, and a way to put songs in it."""

    def setUp(self):
        self.host = make_user('host')
        self.event = self.room()

    def room(self, **kwargs):
        values = {'title': 'Rooftop', 'creator': self.host, 'time_window_start': at(17), 'time_window_end': at(19)}
        values.update(kwargs)
        return EventRoom.objects.create(**values)

    def song(self, title, score=0, added=None, event=None, preview='https://cdn.test/p.mp3', track_id=None):
        track = EventTrack.objects.create(
            event=event or self.event, track_id=track_id or title, title=title, artist='Artist',
            preview_audio_url=preview, score=score, added_by=self.host)
        if added is not None:
            EventTrack.objects.filter(pk=track.pk).update(added_at=added)
            track.refresh_from_db()
        return track

    def playing(self, when, event=None):
        return playback.advance((event or self.event).id, when)

    def title_at(self, when, event=None):
        state = self.playing(when, event)
        return state.track.title if state.track else None


class WhatPlaysTests(ClockTestCase):
    def setUp(self):
        super().setUp()
        # All the songs are in the room before it starts.
        self.a = self.song('A', score=5, added=at(16))
        self.b = self.song('B', score=2, added=at(16, 1))
        self.c = self.song('C', score=0, added=at(16, 2))

    def test_before_the_start_nothing_plays(self):
        state = self.playing(at(16, 59, 59))

        self.assertEqual(state.status, playback.UPCOMING)
        self.assertIsNone(state.track)
        self.assertEqual(state.next_change_at, at(17))
        self.event.refresh_from_db()
        self.assertIsNone(self.event.playback_started_at)

    def test_at_the_start_the_song_with_the_most_votes_plays(self):
        state = self.playing(at(17))

        self.assertEqual(state.status, playback.LIVE)
        self.assertEqual(state.track.title, 'A')
        self.assertEqual(state.started_at, at(17))
        self.assertEqual(state.ends_at, at(17, 0, 30))
        self.assertTrue(state.changed)

    def test_each_song_plays_30_seconds_in_the_order_of_the_votes(self):
        self.assertEqual(self.title_at(at(17, 0, 0)), 'A')
        self.assertEqual(self.title_at(at(17, 0, 29.9)), 'A')
        self.assertEqual(self.title_at(at(17, 0, 30)), 'B')
        self.assertEqual(self.title_at(at(17, 0, 59)), 'B')
        self.assertEqual(self.title_at(at(17, 1, 0)), 'C')

    def test_the_songs_follow_each_other_with_no_gap(self):
        first = self.playing(at(17, 0, 5))
        second = self.playing(at(17, 0, 31))

        # The second one starts at the very moment that the first one ends, not when somebody asked.
        self.assertEqual(second.started_at, first.ends_at)
        self.assertEqual(second.started_at, at(17, 0, 30))

    def test_when_every_song_played_the_list_starts_again_from_the_top(self):
        self.playing(at(17, 0, 0))
        self.playing(at(17, 0, 30))
        self.playing(at(17, 1, 0))

        again = self.playing(at(17, 1, 30))

        self.assertEqual(again.track.title, 'A')
        self.assertEqual(again.cycle, 1)
        self.assertEqual(self.title_at(at(17, 2, 0)), 'B')
        self.assertEqual(self.title_at(at(17, 2, 30)), 'C')
        third = self.playing(at(17, 3, 0))
        self.assertEqual((third.track.title, third.cycle), ('A', 2))

    def test_a_vote_changes_the_next_song_not_the_one_that_plays(self):
        self.assertEqual(self.title_at(at(17, 0, 0)), 'A')

        # C gets many votes while A plays: A goes on, and C comes next (before B).
        EventTrack.objects.filter(pk=self.c.pk).update(score=9)
        self.assertEqual(self.title_at(at(17, 0, 10)), 'A')
        self.assertEqual(self.title_at(at(17, 0, 30)), 'C')
        self.assertEqual(self.title_at(at(17, 1, 0)), 'B')

    def test_a_song_that_gets_the_most_votes_after_it_played_waits_for_the_next_turn(self):
        self.playing(at(17, 0, 0))
        self.playing(at(17, 0, 30))
        # A has the most votes, but it played in this turn: C is next, then the list starts again.
        EventTrack.objects.filter(pk=self.a.pk).update(score=50)

        self.assertEqual(self.title_at(at(17, 1, 0)), 'C')
        self.assertEqual(self.title_at(at(17, 1, 30)), 'A')

    def test_a_song_suggested_while_the_room_plays_plays_in_this_turn(self):
        self.assertEqual(self.title_at(at(17, 0, 0)), 'A')
        self.assertEqual(self.title_at(at(17, 0, 30)), 'B')

        # D comes while B plays, with more votes than C: it is the next one.
        self.song('D', score=1, added=at(17, 0, 40))

        self.assertEqual(self.title_at(at(17, 1, 0)), 'D')
        self.assertEqual(self.title_at(at(17, 1, 30)), 'C')
        self.assertEqual(self.title_at(at(17, 2, 0)), 'A')

    def test_everybody_gets_the_same_song_at_the_same_moment(self):
        first = self.playing(at(17, 0, 45))
        second = self.playing(at(17, 0, 45))
        late = self.playing(at(17, 0, 52))

        for state in (first, second, late):
            self.assertEqual(state.track.pk, self.b.pk)
            self.assertEqual(state.started_at, at(17, 0, 30))
        # A phone that comes seven seconds later hears the same song, seven seconds further.
        self.assertEqual(second.payload()['position_ms'], 15000)
        self.assertEqual(late.payload()['position_ms'], 22000)

    def test_the_song_only_changes_once_when_many_ask_together(self):
        first = self.playing(at(17, 0, 31))
        second = self.playing(at(17, 0, 31))

        self.assertTrue(first.changed)
        self.assertFalse(second.changed)
        self.assertEqual(first.track.pk, second.track.pk)

    def test_a_clock_that_nobody_asked_for_an_hour_goes_through_it_at_once(self):
        state = self.playing(at(18, 0, 7))

        # 120 songs of 30 seconds went by: 40 turns of the 3 songs, and the first one plays again.
        self.assertEqual(state.track.title, 'A')
        self.assertEqual(state.started_at, at(18))
        self.assertEqual(state.cycle, 40)
        self.assertEqual(state.payload()['position_ms'], 7000)

    def test_one_long_silence_gives_what_many_small_steps_give(self):
        steady = self.room(title='Steady')
        for number, (title, score) in enumerate([('A', 5), ('B', 2), ('C', 0)]):
            self.song(title, score=score, added=at(16, number), event=steady)

        for offset in (25, 61, 95, 130, 200, 275, 301, 405, 600, 1234, 1835, 3601):
            # The same room, asked for the first time at this moment...
            fresh = self.room(title=f'Fresh {offset}')
            for number, (title, score) in enumerate([('A', 5), ('B', 2), ('C', 0)]):
                self.song(title, score=score, added=at(16, number), event=fresh)
            jump = self.playing(at(17, 0, offset), fresh)
            # ... and the room that was asked every 20 seconds until then.
            moment = 0
            while moment + 20 <= offset:
                moment += 20
                self.playing(at(17, 0, moment), steady)
            step = self.playing(at(17, 0, offset), steady)

            self.assertEqual(
                (jump.track.title, jump.started_at, jump.cycle),
                (step.track.title, step.started_at, step.cycle),
                f'{offset} seconds after the start')

    def test_a_long_silence_in_a_room_with_no_end_is_fast(self):
        old = self.room(title='Always', time_window_start=None, time_window_end=None)
        self.song('X', added=at(0) - timedelta(days=400), event=old)
        self.song('Y', added=at(0) - timedelta(days=400), event=old)

        state = self.playing(at(10), old)

        self.assertEqual(state.status, playback.LIVE)
        self.assertIn(state.track.title, {'X', 'Y'})
        self.assertLess(state.at - state.started_at, playback.SLOT)

    def test_the_room_ends_with_its_time(self):
        self.assertEqual(self.playing(at(18, 59, 59)).status, playback.LIVE)

        state = self.playing(at(19))

        self.assertEqual(state.status, playback.ENDED)
        self.assertIsNone(state.track)

    def test_the_last_song_is_cut_when_the_room_ends(self):
        short = self.room(title='Short', time_window_end=at(17, 0, 45))
        self.song('A', event=short)
        self.song('B', event=short)

        state = self.playing(at(17, 0, 40), short)

        # The second song started at 17:00:30 and would end at 17:01:00, but the room ends at 17:00:45.
        self.assertEqual(state.track.title, 'B')
        self.assertEqual(state.ends_at, at(17, 0, 45))
        self.assertEqual(self.playing(at(17, 0, 45), short).status, playback.ENDED)

    def test_the_first_song_starts_at_the_start_of_the_room_even_if_nobody_asked_before(self):
        state = self.playing(at(17, 0, 12))

        self.assertEqual(state.track.title, 'A')
        self.assertEqual(state.started_at, at(17))
        self.assertEqual(state.payload()['position_ms'], 12000)

    def test_one_song_plays_again_and_again(self):
        alone = self.room(title='Alone')
        self.song('Only', event=alone, added=at(16))

        states = [self.playing(at(17, 0, seconds), alone) for seconds in (0, 30, 60, 90)]

        self.assertEqual({state.track.title for state in states}, {'Only'})
        self.assertEqual([state.cycle for state in states], [0, 1, 2, 3])


class ASpecialRoomTests(ClockTestCase):
    def test_a_room_with_no_song_waits(self):
        state = self.playing(at(17, 5))

        self.assertEqual(state.status, playback.LIVE)
        self.assertIsNone(state.track)
        self.assertFalse(state.changed)
        self.assertIsNone(state.next_change_at)

    def test_the_first_song_starts_the_room_at_the_moment_it_comes(self):
        self.assertIsNone(self.title_at(at(17, 5)))
        self.song('Late', added=at(17, 20))

        state = self.playing(at(17, 20, 5))

        # The room waited for it: it starts when the song came (17:20), not at 17:00.
        self.assertEqual(state.track.title, 'Late')
        self.assertEqual(state.started_at, at(17, 20))
        self.assertEqual(state.payload()['position_ms'], 5000)

    def test_a_room_with_no_time_plays_all_the_time(self):
        always = self.room(title='Always', time_window_start=None, time_window_end=None)
        self.song('A', score=2, added=at(16), event=always)
        self.song('B', score=1, added=at(16), event=always)

        first = self.playing(at(16, 0, 10), always)
        second = self.playing(at(16, 0, 35), always)

        self.assertEqual((first.status, first.track.title), (playback.LIVE, 'A'))
        self.assertEqual(second.track.title, 'B')
        self.assertIsNone(first.payload()['window_start'])
        self.assertIsNone(first.payload()['window_end'])

    def test_a_song_that_cannot_be_played_is_skipped(self):
        self.song('No sound', score=9, preview=None, track_id='abc')
        self.song('Good', score=1)
        # No preview address, but a Deezer id gives one: the phones can play it.
        self.song('From Deezer', score=0, preview=None, track_id='3135556')

        self.assertEqual(self.title_at(at(17, 0, 0)), 'Good')
        self.assertEqual(self.title_at(at(17, 0, 30)), 'From Deezer')
        self.assertEqual(self.title_at(at(17, 1, 0)), 'Good')

    def test_a_room_with_only_songs_that_cannot_be_played_waits(self):
        self.song('No sound', preview=None, track_id='abc')

        state = self.playing(at(17, 1))

        self.assertEqual((state.status, state.track), (playback.LIVE, None))

    def test_a_room_that_was_never_asked_has_nothing_saved(self):
        self.song('A')
        self.event.refresh_from_db()

        self.assertIsNone(self.event.playback_track)
        self.assertIsNone(self.event.playback_started_at)
        self.assertEqual(self.event.playback_cycle, 0)

    def test_what_plays_is_saved_in_the_room(self):
        song = self.song('A')

        self.playing(at(17, 0, 10))

        self.event.refresh_from_db()
        self.assertEqual(self.event.playback_track_id, song.pk)
        self.assertEqual(self.event.playback_started_at, at(17))


class PayloadTests(ClockTestCase):
    def test_the_message_is_plain_json_and_has_everything_the_phones_need(self):
        self.song('A', added=at(16))

        message = playback.advance(self.event.id, at(17, 0, 12)).payload()

        # The channel layer (msgpack) and the socket (JSON) need plain text, numbers and lists.
        json.dumps(message)
        self.assertEqual(message['type'], 'PLAYBACK')
        self.assertEqual(message['status'], 'LIVE')
        self.assertEqual(message['server_time'], playback.millis(at(17, 0, 12)))
        self.assertEqual(message['started_at'], playback.millis(at(17)))
        self.assertEqual(message['position_ms'], 12000)
        self.assertEqual(message['length_ms'], 30000)
        self.assertEqual(message['ends_at'], playback.millis(at(17, 0, 30)))
        self.assertEqual(message['next_change_at'], message['ends_at'])
        self.assertEqual(message['track']['title'], 'A')
        self.assertEqual(message['track']['preview_audio_url'], 'https://cdn.test/p.mp3')
        self.assertEqual(message['window_start'], at(17).isoformat())

    def test_a_room_that_did_not_start_says_when_it_will(self):
        self.song('A')

        message = playback.advance(self.event.id, at(16, 30)).payload()

        self.assertEqual(message['status'], 'UPCOMING')
        self.assertIsNone(message['track'])
        self.assertIsNone(message['started_at'])
        self.assertIsNone(message['position_ms'])
        self.assertEqual(message['next_change_at'], playback.millis(at(17)))

    def test_the_time_of_the_server_is_a_whole_number_of_milliseconds(self):
        self.assertEqual(playback.millis(DAY), 1_795_132_800_000)
        self.assertIsNone(playback.millis(None))


class ThePlaybackCallTests(ClockTestCase):
    def setUp(self):
        super().setUp()
        self.song('A', score=3, added=at(16))
        self.song('B', score=1, added=at(16, 1))
        self.guest = make_user('guest')
        self.stranger = make_user('stranger')

    def get(self, user, event=None, when=at(17, 0, 40)):
        client = APIClient()
        if user is not None:
            client.force_authenticate(user=user)
        with patch('apps.events.playback.now', return_value=when):
            return client.get(f'/api/events/{(event or self.event).id}/playback/')

    def test_a_login_is_needed(self):
        self.assertEqual(self.get(None).status_code, status.HTTP_401_UNAUTHORIZED)

    def test_somebody_who_can_see_the_room_gets_what_plays(self):
        res = self.get(self.guest)

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual(res.data['type'], 'PLAYBACK')
        self.assertEqual(res.data['status'], 'LIVE')
        self.assertEqual(res.data['track']['title'], 'B')
        self.assertEqual(res.data['server_time'], playback.millis(at(17, 0, 40)))
        self.assertEqual(res.data['position_ms'], 10000)

    def test_two_users_get_the_same_song_and_the_same_start(self):
        one, other = self.get(self.guest), self.get(self.host)

        self.assertEqual(one.data['track']['id'], other.data['track']['id'])
        self.assertEqual(one.data['started_at'], other.data['started_at'])

    def test_a_private_room_is_a_404_for_somebody_who_cannot_see_it(self):
        private = self.room(title='Secret', is_public=False)
        self.song('S', event=private)
        EventInvite.objects.create(event=private, user=self.guest)

        self.assertEqual(self.get(self.stranger, private).status_code, status.HTTP_404_NOT_FOUND)
        self.assertEqual(self.get(self.guest, private).status_code, status.HTTP_200_OK)
        self.assertEqual(self.get(self.host, private).status_code, status.HTTP_200_OK)

    def test_a_room_that_does_not_exist_is_a_404(self):
        client = APIClient()
        client.force_authenticate(user=self.guest)

        res = client.get('/api/events/00000000-0000-0000-0000-000000000000/playback/')

        self.assertEqual(res.status_code, status.HTTP_404_NOT_FOUND)

    def test_before_and_after_the_room(self):
        self.assertEqual(self.get(self.guest, when=at(16)).data['status'], 'UPCOMING')
        self.assertEqual(self.get(self.guest, when=at(19, 5)).data['status'], 'ENDED')

    def test_it_is_in_the_docs(self):
        docs = schema()

        operation = docs['paths']['/api/events/{event_id}/playback/']['get']
        ref = operation['responses']['200']['content']['application/json']['schema']['$ref'].split('/')[-1]
        answer = docs['components']['schemas'][ref]
        self.assertEqual(ref, 'PlaybackAnswer')
        for field in ('type', 'status', 'server_time', 'track', 'started_at', 'position_ms', 'length_ms',
                      'ends_at', 'next_change_at', 'cycle', 'window_start', 'window_end'):
            self.assertIn(field, answer['properties'])
        self.assertEqual(answer['properties']['position_ms']['type'], 'integer')


class AfterASuggestionTests(ClockTestCase):
    def test_a_room_that_waited_starts_with_the_first_song(self):
        # The room is live now (no window), and has no song.
        live = self.room(title='Now', time_window_start=None, time_window_end=None)
        self.assertFalse(playback.advance(live.id).changed)
        self.song('First', event=live)

        with patch('apps.events.playback.broadcast_playback') as told:
            playback.after_queue_change(live.id)

        self.assertEqual(told.call_count, 1)
        self.assertEqual(told.call_args.args[1]['track']['title'], 'First')

    def test_a_room_that_plays_already_says_nothing(self):
        live = self.room(title='Now', time_window_start=None, time_window_end=None)
        self.song('First', event=live, added=playback.now() - timedelta(seconds=5))
        playback.after_queue_change(live.id)
        self.song('Second', event=live)

        with patch('apps.events.playback.broadcast_playback') as told:
            playback.after_queue_change(live.id)

        # The song that plays does not change, so nobody is told.
        told.assert_not_called()

    def test_a_room_that_did_not_start_says_nothing(self):
        self.song('First')

        with patch('apps.events.playback.broadcast_playback') as told:
            with patch('apps.events.playback.now', return_value=at(16)):
                playback.after_queue_change(self.event.id)

        told.assert_not_called()

    def test_a_problem_of_the_clock_does_not_stop_the_suggestion(self):
        with patch('apps.events.playback.advance', side_effect=RuntimeError('boom')):
            with self.assertLogs('apps.events.playback', level='ERROR'):
                playback.after_queue_change(self.event.id)
