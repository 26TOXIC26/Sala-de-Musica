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
