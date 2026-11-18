from rest_framework import generics, viewsets, permissions, status, serializers, views
from rest_framework.response import Response
from rest_framework.decorators import action
from rest_framework.parsers import MultiPartParser
from rest_framework.throttling import ScopedRateThrottle
from django.db.models import Q
from django.contrib.auth import get_user_model
from drf_spectacular.utils import extend_schema, OpenApiParameter, OpenApiResponse, PolymorphicProxySerializer
from .avatars import AVATAR_MAX_BYTES, TOO_BIG, delete_avatar_file
from .models import Friendship
from .serializers import (
    AvatarUploadSerializer, MyProfileSerializer, PlanSerializer, PublicProfileSerializer,
    FriendProfileSerializer, FriendshipSerializer
)

User = get_user_model()

@extend_schema(tags=['Users'])
class MyProfileView(generics.RetrieveUpdateAPIView):
    serializer_class = MyProfileSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_object(self):
        return self.request.user

@extend_schema(tags=['Users'])
class MyPlanView(views.APIView):
    permission_classes = [permissions.IsAuthenticated]

    @extend_schema(request=PlanSerializer, responses={200: MyProfileSerializer})
    def post(self, request):
        body = PlanSerializer(data=request.data)
        body.is_valid(raise_exception=True)
        user = request.user
        user.plan = body.validated_data['plan']
        user.save(update_fields=['plan'])
        return Response(MyProfileSerializer(user, context={'request': request}).data)

@extend_schema(tags=['Users'])
class MyAvatarView(views.APIView):
    permission_classes = [permissions.IsAuthenticated]
    parser_classes = [MultiPartParser]
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = 'avatar'

    @extend_schema(
        request={'multipart/form-data': AvatarUploadSerializer},
        responses={200: MyProfileSerializer, 400: OpenApiResponse(description='The file is not a picture, or it is too big.')},
    )
    def put(self, request):
        try:
            length = int(request.META.get('CONTENT_LENGTH') or 0)
        except ValueError:
            return Response({'avatar': ['The upload has a wrong length.']}, status=status.HTTP_400_BAD_REQUEST)
        if length > AVATAR_MAX_BYTES + 1024 * 1024:
            return Response({'avatar': [TOO_BIG]}, status=status.HTTP_400_BAD_REQUEST)
        body = AvatarUploadSerializer(data=request.data)
        body.is_valid(raise_exception=True)
        picture = body.validated_data['avatar']

        user = request.user
        old = user.avatar.name if user.avatar else None
        user.avatar.save(picture.name, picture, save=False)
        user.avatar_url = None
        user.save(update_fields=['avatar', 'avatar_url'])
        delete_avatar_file(old)
        return Response(MyProfileSerializer(user, context={'request': request}).data)

    @extend_schema(request=None, responses={200: MyProfileSerializer})
    def delete(self, request):
        user = request.user
        old = user.avatar.name if user.avatar else None
        user.avatar = None
        user.avatar_url = None
        user.save(update_fields=['avatar', 'avatar_url'])
        delete_avatar_file(old)
        return Response(MyProfileSerializer(user, context={'request': request}).data)

@extend_schema(
    tags=['Users'],
    responses={200: PolymorphicProxySerializer(
        component_name='UserProfile',
        serializers=[PublicProfileSerializer, FriendProfileSerializer, MyProfileSerializer],
        resource_type_field_name=None,
    )},
)
class UserProfileDetailView(generics.RetrieveAPIView):
    queryset = User.objects.all()
    permission_classes = [permissions.IsAuthenticated]
    lookup_url_kwarg = 'user_id'

    def retrieve(self, request, *args, **kwargs):
        target_user = self.get_object()
        current_user = request.user

        if target_user == current_user:
            return Response(MyProfileSerializer(target_user, context={'request': request}).data)

        is_friend = Friendship.objects.filter(
            Q(sender=current_user, receiver=target_user, status='ACCEPTED') |
            Q(sender=target_user, receiver=current_user, status='ACCEPTED')
        ).exists()

        if is_friend:
            serializer = FriendProfileSerializer(target_user, context={'request': request})
        else:
            serializer = PublicProfileSerializer(target_user, context={'request': request})

        return Response(serializer.data)

@extend_schema(
    tags=['Users'],
    parameters=[
        OpenApiParameter(
            name='q',
            description='Search query to match against display name or email (e.g. "admin", "bob")',
            required=True,
            type=str,
            location=OpenApiParameter.QUERY
        )
    ]
)
class UserSearchView(generics.ListAPIView):
    serializer_class = PublicProfileSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        query = self.request.query_params.get('q', '').strip()
        if not query:
            return User.objects.none()
        return User.objects.filter(
            Q(display_name__icontains=query) | Q(email__icontains=query)
        ).exclude(id=self.request.user.id)[:20]

@extend_schema(tags=['Friends'])
class FriendshipViewSet(viewsets.ModelViewSet):
    serializer_class = FriendshipSerializer
    permission_classes = [permissions.IsAuthenticated]
    http_method_names = ['get', 'post', 'delete', 'head', 'options']
    lookup_url_kwarg = 'friendship_id'

    def get_queryset(self):
        if getattr(self, 'swagger_fake_view', False):
            return Friendship.objects.none()
        user = self.request.user
        return Friendship.objects.filter(Q(sender=user) | Q(receiver=user))

    def perform_create(self, serializer):
        receiver_id = self.request.data.get('receiver')
        if str(self.request.user.id) == str(receiver_id):
            raise serializers.ValidationError("You cannot send a friend request to yourself.")
        receiver = serializer.validated_data['receiver']
        between = Friendship.objects.filter(
            Q(sender=self.request.user, receiver=receiver) | Q(sender=receiver, receiver=self.request.user)
        ).exclude(sender=receiver, status='REJECTED')
        if between.filter(status='ACCEPTED').exists():
            raise serializers.ValidationError("You are already friends.")
        if between.exists():
            raise serializers.ValidationError("A friend request already exists.")
        serializer.save(sender=self.request.user, status='PENDING')

    @action(detail=False, methods=['get'])
    def received(self, request):
        pending = Friendship.objects.filter(receiver=request.user, status='PENDING').order_by('-created_at')
        serializer = FriendshipSerializer(pending, many=True, context={'request': request})
        return Response(serializer.data)

    @action(detail=False, methods=['get'])
    def sent(self, request):
        sent_reqs = Friendship.objects.filter(sender=request.user).order_by('-created_at')
        serializer = FriendshipSerializer(sent_reqs, many=True, context={'request': request})
        return Response(serializer.data)

    @action(detail=True, methods=['post'])
    def accept(self, request, friendship_id=None):
        friendship = self.get_object()
        if friendship.receiver != request.user:
            return Response({'error': 'Only the recipient can accept a friend request.'}, status=status.HTTP_403_FORBIDDEN)
        friendship.status = 'ACCEPTED'
        friendship.save(update_fields=['status', 'updated_at'])
        return Response({'message': 'Friend request accepted.', 'friendship': FriendshipSerializer(friendship, context={'request': request}).data})

    @action(detail=True, methods=['post'])
    def reject(self, request, friendship_id=None):
        friendship = self.get_object()
        if friendship.receiver != request.user:
            return Response({'error': 'Only the recipient can reject a friend request.'}, status=status.HTTP_403_FORBIDDEN)
        friendship.status = 'REJECTED'
        friendship.save(update_fields=['status', 'updated_at'])
        return Response({'message': 'Friend request rejected.'})
