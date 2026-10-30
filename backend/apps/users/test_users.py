from django.test import TestCase
from django.contrib.auth import get_user_model
from rest_framework.test import APIClient
from rest_framework import status
from apps.users.models import Friendship

User = get_user_model()

class UsersAndFriendshipTests(TestCase):
    def setUp(self):
        self.client = APIClient()
        
        # User 1: Alice
        self.alice = User.objects.create_user(
            email='alice@42.fr',
            password='Password123!',
            display_name='Alice Wonder',
            is_email_verified=True,
            public_bio='Public bio Alice',
            friends_only_bio='Friends only bio Alice',
            private_notes='Private secret Alice',
            music_preferences=['Techno', 'House']
        )
        
        # User 2: Bob
        self.bob = User.objects.create_user(
            email='bob@42.fr',
            password='Password123!',
            display_name='Bob Marley',
            is_email_verified=True,
            public_bio='Public bio Bob',
            friends_only_bio='Friends only bio Bob',
            private_notes='Private secret Bob',
            music_preferences=['Reggae', 'Dub']
        )

    def test_my_profile_access_and_update(self):
        self.client.force_authenticate(user=self.alice)
        res = self.client.get('/api/users/me/')
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        # Owner sees all 3 tiers
        self.assertEqual(res.data['public_bio'], 'Public bio Alice')
        self.assertEqual(res.data['friends_only_bio'], 'Friends only bio Alice')
        self.assertEqual(res.data['private_notes'], 'Private secret Alice')
        self.assertEqual(res.data['music_preferences'], ['Techno', 'House'])

        # Update profile & music preferences
        put_res = self.client.patch('/api/users/me/', {
            'display_name': 'Alice Wonder Updated',
            'public_bio': 'New public bio',
            'music_preferences': ['Ambient', 'Jazz']
        }, format='json')
        self.assertEqual(put_res.status_code, status.HTTP_200_OK)
        self.assertEqual(put_res.data['display_name'], 'Alice Wonder Updated')
        self.assertEqual(put_res.data['music_preferences'], ['Ambient', 'Jazz'])

    def test_stranger_profile_visibility_tier(self):
        # Alice views Bob before they are friends
        self.client.force_authenticate(user=self.alice)
        res = self.client.get(f'/api/users/{self.bob.id}/')
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        
        # Stranger sees public info & music tastes
        self.assertEqual(res.data['display_name'], 'Bob Marley')
        self.assertEqual(res.data['public_bio'], 'Public bio Bob')
        self.assertEqual(res.data['music_preferences'], ['Reggae', 'Dub'])
        
        # Stranger MUST NOT see friends_only_bio or private_notes
        self.assertNotIn('friends_only_bio', res.data)
        self.assertNotIn('private_notes', res.data)

    def test_friendship_request_and_acceptance_flow(self):
        # 1. Alice sends friend request to Bob
        self.client.force_authenticate(user=self.alice)
        res = self.client.post('/api/users/friendships/', {'receiver': str(self.bob.id)})
        self.assertEqual(res.status_code, status.HTTP_201_CREATED)
        self.assertEqual(res.data['status'], 'PENDING')
        friendship_id = res.data['id']

        # 2. Cannot send friend request to yourself
        self_res = self.client.post('/api/users/friendships/', {'receiver': str(self.alice.id)})
        self.assertEqual(self_res.status_code, status.HTTP_400_BAD_REQUEST)

        # 3. Alice cannot accept her own sent request (only receiver can accept)
        accept_fail = self.client.post(f'/api/users/friendships/{friendship_id}/accept/')
        self.assertEqual(accept_fail.status_code, status.HTTP_403_FORBIDDEN)

        # 4. Bob authenticates and accepts the request
        self.client.force_authenticate(user=self.bob)
        accept_res = self.client.post(f'/api/users/friendships/{friendship_id}/accept/')
        self.assertEqual(accept_res.status_code, status.HTTP_200_OK)
        self.assertEqual(accept_res.data['friendship']['status'], 'ACCEPTED')

        # 5. Now Alice views Bob as an ACCEPTED friend
        self.client.force_authenticate(user=self.alice)
        friend_res = self.client.get(f'/api/users/{self.bob.id}/')
        self.assertEqual(friend_res.status_code, status.HTTP_200_OK)
        
        # Friends-only bio is NOW visible!
        self.assertEqual(friend_res.data['friends_only_bio'], 'Friends only bio Bob')
        
        # Private notes remain strictly hidden from friend
        self.assertNotIn('private_notes', friend_res.data)

    def test_nobody_can_change_a_friend_request_with_put_or_patch(self):
        """Gap G2: the sender could write status=ACCEPTED and accept their own request."""
        self.client.force_authenticate(user=self.alice)
        res = self.client.post('/api/users/friendships/', {'receiver': str(self.bob.id)})
        self.assertEqual(res.status_code, status.HTTP_201_CREATED)
        url = f"/api/users/friendships/{res.data['id']}/"

        # The sender is refused, with PATCH and with PUT.
        patch = self.client.patch(url, {'status': 'ACCEPTED'}, format='json')
        self.assertEqual(patch.status_code, status.HTTP_405_METHOD_NOT_ALLOWED)
        put = self.client.put(
            url, {'receiver': str(self.bob.id), 'status': 'ACCEPTED'}, format='json'
        )
        self.assertEqual(put.status_code, status.HTTP_405_METHOD_NOT_ALLOWED)
        self.assertEqual(Friendship.objects.get(id=res.data['id']).status, 'PENDING')

        # The receiver is refused too: Bob accepts with `accept`, not with PATCH.
        self.client.force_authenticate(user=self.bob)
        receiver_patch = self.client.patch(url, {'status': 'ACCEPTED'}, format='json')
        self.assertEqual(receiver_patch.status_code, status.HTTP_405_METHOD_NOT_ALLOWED)
        self.assertEqual(Friendship.objects.get(id=res.data['id']).status, 'PENDING')

        # The two real ways still work.
        accept = self.client.post(f'{url}accept/')
        self.assertEqual(accept.status_code, status.HTTP_200_OK)
        self.assertEqual(Friendship.objects.get(id=res.data['id']).status, 'ACCEPTED')

    def test_a_request_is_always_pending_when_it_is_made(self):
        """A sender cannot make an accepted request by writing the status in the POST."""
        self.client.force_authenticate(user=self.alice)
        res = self.client.post(
            '/api/users/friendships/',
            {'receiver': str(self.bob.id), 'status': 'ACCEPTED'},
            format='json',
        )
        self.assertEqual(res.status_code, status.HTTP_201_CREATED)
        self.assertEqual(res.data['status'], 'PENDING')

    def test_a_stranger_cannot_touch_a_friend_request(self):
        """Somebody who is not in the request does not even see it (404)."""
        self.client.force_authenticate(user=self.alice)
        res = self.client.post('/api/users/friendships/', {'receiver': str(self.bob.id)})
        stranger = User.objects.create_user(
            email='carol@42.fr', password='Password123!', display_name='Carol',
            is_email_verified=True,
        )
        self.client.force_authenticate(user=stranger)
        url = f"/api/users/friendships/{res.data['id']}/"
        self.assertEqual(self.client.get(url).status_code, status.HTTP_404_NOT_FOUND)
        self.assertEqual(
            self.client.post(f'{url}accept/').status_code, status.HTTP_404_NOT_FOUND
        )
        self.assertEqual(self.client.delete(url).status_code, status.HTTP_404_NOT_FOUND)
        self.assertEqual(Friendship.objects.get(id=res.data['id']).status, 'PENDING')

    # ---- One request between two people (gap G21)

    def ask(self, sender, receiver):
        self.client.force_authenticate(user=sender)
        return self.client.post('/api/users/friendships/', {'receiver': str(receiver.id)})

    def test_a_second_request_is_refused_with_a_sentence_not_a_crash(self):
        self.assertEqual(self.ask(self.alice, self.bob).status_code, status.HTTP_201_CREATED)

        res = self.ask(self.alice, self.bob)

        self.assertEqual(res.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(res.data, ['A friend request already exists.'])
        self.assertEqual(Friendship.objects.count(), 1)

    def test_a_request_in_the_other_direction_is_refused_too(self):
        self.assertEqual(self.ask(self.alice, self.bob).status_code, status.HTTP_201_CREATED)

        res = self.ask(self.bob, self.alice)

        self.assertEqual(res.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(res.data, ['A friend request already exists.'])
        self.assertEqual(Friendship.objects.count(), 1)

    def test_friends_cannot_ask_each_other_again(self):
        Friendship.objects.create(sender=self.alice, receiver=self.bob, status='ACCEPTED')

        for sender, receiver in ((self.alice, self.bob), (self.bob, self.alice)):
            res = self.ask(sender, receiver)
            self.assertEqual(res.status_code, status.HTTP_400_BAD_REQUEST)
            self.assertEqual(res.data, ['You are already friends.'])
        self.assertEqual(Friendship.objects.count(), 1)

    def test_a_refused_person_cannot_ask_again_but_the_one_who_refused_can(self):
        # Bob refused the request of Alice.
        Friendship.objects.create(sender=self.alice, receiver=self.bob, status='REJECTED')

        again = self.ask(self.alice, self.bob)
        changed_mind = self.ask(self.bob, self.alice)

        self.assertEqual(again.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(again.data, ['A friend request already exists.'])
        self.assertEqual(changed_mind.status_code, status.HTTP_201_CREATED)
        self.assertEqual(changed_mind.data['status'], 'PENDING')


class ProfileLimitsTests(TestCase):
    """`PATCH users/me/` keeps a profile within limits (gap G20): before, it took genres of any kind and
    number, a picture address of any scheme and texts of any length."""

    def setUp(self):
        self.user = User.objects.create_user(email='maya@42.fr', password='Password123!', display_name='Maya',
                                             is_email_verified=True)
        self.client = APIClient()
        self.client.force_authenticate(user=self.user)

    def change(self, **fields):
        return self.client.patch('/api/users/me/', fields, format='json')

    def test_up_to_20_genres_of_up_to_30_letters(self):
        genres = [f'Genre {n:02d}'.ljust(30, 'x') for n in range(20)]

        res = self.change(music_preferences=genres)

        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual(res.data['music_preferences'], genres)

    def test_genres_that_are_too_many_too_long_or_not_a_list_of_names_are_refused(self):
        for wrong in ([f'Genre {n}' for n in range(21)], ['x' * 31], ['Jazz', ''], 'Jazz', {'a': 'Jazz'},
                      [['Jazz']], None):
            res = self.change(music_preferences=wrong)
            self.assertEqual(res.status_code, status.HTTP_400_BAD_REQUEST, wrong)
            self.assertIn('music_preferences', res.data, wrong)
        self.user.refresh_from_db()
        self.assertEqual(self.user.music_preferences, [])

    def test_the_picture_address_cannot_be_written(self):
        # Mini phase 8.8: a web address as a picture made the phone of every viewer load it (their IP went to its
        # owner, and it could be a page of their home network). It is read-only now, like the email.
        for value in ('https://example.com/me.jpg', 'http://192.168.1.1/reboot', 'javascript:alert(1)', '', None):
            res = self.change(avatar_url=value, display_name='Still me')
            self.assertEqual(res.status_code, status.HTTP_200_OK, value)
            self.assertIsNone(res.data['avatar_url'], value)
            self.assertEqual(res.data['display_name'], 'Still me', value)
        self.user.refresh_from_db()
        self.assertIsNone(self.user.avatar_url)

    def test_the_picture_of_google_stays_when_the_profile_changes(self):
        self.user.avatar_url = 'https://lh3.googleusercontent.com/a/me'
        self.user.save()
        res = self.change(avatar_url='https://example.com/other.jpg', public_bio='Hello')
        self.assertEqual(res.data['avatar_url'], 'https://lh3.googleusercontent.com/a/me')
        self.user.refresh_from_db()
        self.assertEqual(self.user.avatar_url, 'https://lh3.googleusercontent.com/a/me')

    def test_the_texts_have_a_maximum(self):
        for field, most in (('public_bio', 300), ('friends_only_bio', 1000), ('private_notes', 1000)):
            self.assertEqual(self.change(**{field: 'a' * most}).status_code, status.HTTP_200_OK, field)
            res = self.change(**{field: 'b' * (most + 1)})
            self.assertEqual(res.status_code, status.HTTP_400_BAD_REQUEST, field)
            self.assertIn(field, res.data, field)
            self.user.refresh_from_db()
            self.assertEqual(getattr(self.user, field), 'a' * most, field)
