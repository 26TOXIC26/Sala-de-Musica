from drf_spectacular.utils import OpenApiResponse, extend_schema, inline_serializer
from rest_framework import generics, permissions, serializers, status
from rest_framework.response import Response
from rest_framework.throttling import ScopedRateThrottle
from rest_framework.views import APIView

from core.api_docs import ErrorAnswer

from .models import Device, DeviceDelegation
from .serializers import (
    CommandSerializer, DelegateSerializer, DelegationSerializer, DeviceSerializer,
    RegisterDeviceSerializer, SharedDeviceSerializer,
)
from .services import (
    delegations_of, friend_ids, may_do, register_device, role_of, send_command, send_removed,
    send_revoked, visible_device_or_404,
)


@extend_schema(tags=['Devices'])
class DeviceListView(generics.GenericAPIView):
    serializer_class = DeviceSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        return Device.objects.filter(owner=self.request.user).prefetch_related('delegations__user')

    @extend_schema(responses=DeviceSerializer(many=True))
    def get(self, request):
        return Response(DeviceSerializer(self.get_queryset(), many=True, context={'request': request}).data)

    @extend_schema(
        request=RegisterDeviceSerializer,
        responses={201: DeviceSerializer, 200: OpenApiResponse(DeviceSerializer, description='The device was already registered: it is updated.')},
    )
    def post(self, request):
        body = RegisterDeviceSerializer(data=request.data)
        body.is_valid(raise_exception=True)
        device, created = register_device(request.user, **body.validated_data)
        return Response(DeviceSerializer(device, context={'request': request}).data, status=status.HTTP_201_CREATED if created else status.HTTP_200_OK)


@extend_schema(tags=['Devices'])
class SharedWithMeView(generics.ListAPIView):
    serializer_class = SharedDeviceSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        return delegations_of(self.request.user).select_related('device', 'device__owner')


@extend_schema(tags=['Devices'])
class DeviceDetailView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    @extend_schema(responses={200: OpenApiResponse(
        DeviceSerializer, description='The owner gets this; a friend who got the device gets one item of shared-with-me.')})
    def get(self, request, device_id):
        device = visible_device_or_404(request.user, device_id)
        if device.owner_id == request.user.id:
            return Response(DeviceSerializer(device, context={'request': request}).data)
        delegation = delegations_of(request.user).select_related('device__owner').get(device=device)
        return Response(SharedDeviceSerializer(delegation, context={'request': request}).data)

    @extend_schema(responses={204: None})
    def delete(self, request, device_id):
        device = visible_device_or_404(request.user, device_id)
        if device.owner_id != request.user.id:
            return Response({'error': 'Only the owner can remove a device.'}, status=status.HTTP_403_FORBIDDEN)
        device.delete()
        send_removed(device_id)
        return Response(status=status.HTTP_204_NO_CONTENT)


@extend_schema(tags=['Devices'])
class DelegateView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    @extend_schema(
        request=DelegateSerializer,
        responses={201: DelegationSerializer, 200: OpenApiResponse(DelegationSerializer, description='The friend had a scope: it is changed.')},
    )
    def post(self, request, device_id):
        device = visible_device_or_404(request.user, device_id)
        if device.owner_id != request.user.id:
            return Response({'error': 'Only the owner can give the control of a device.'}, status=status.HTTP_403_FORBIDDEN)
        body = DelegateSerializer(data=request.data)
        body.is_valid(raise_exception=True)
        friend_id = body.validated_data['user_id']
        if friend_id not in friend_ids(request.user):
            raise serializers.ValidationError({'user_id': ['You can give the control only to an accepted friend.']})
        delegation, created = DeviceDelegation.objects.update_or_create(
            device=device, user_id=friend_id, defaults={'scope': body.validated_data['scope']})
        return Response(DelegationSerializer(delegation, context={'request': request}).data,
                        status=status.HTTP_201_CREATED if created else status.HTTP_200_OK)


@extend_schema(tags=['Devices'])
class RevokeView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    @extend_schema(responses={204: None})
    def delete(self, request, device_id, user_id):
        device = visible_device_or_404(request.user, device_id)
        if request.user.id not in (device.owner_id, user_id):
            return Response({'error': 'Only the owner, or the friend who has the control, can stop it.'},
                            status=status.HTTP_403_FORBIDDEN)
        deleted, _ = DeviceDelegation.objects.filter(device=device, user_id=user_id).delete()
        if not deleted:
            return Response({'error': 'This person has no control of this device.'}, status=status.HTTP_404_NOT_FOUND)
        send_revoked(device.id, user_id)
        return Response(status=status.HTTP_204_NO_CONTENT)


@extend_schema(tags=['Devices'])
class CommandView(APIView):
    permission_classes = [permissions.IsAuthenticated]
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = 'device_command'

    @extend_schema(
        request=CommandSerializer,
        responses={
            202: OpenApiResponse(inline_serializer('CommandSentAnswer', {'status': serializers.CharField()}),
                                 description='Sent to the device.'),
            403: OpenApiResponse(ErrorAnswer, description='The scope does not allow this action.'),
            409: OpenApiResponse(ErrorAnswer, description='The device is not connected.'),
        },
    )
    def post(self, request, device_id):
        device = visible_device_or_404(request.user, device_id)
        body = CommandSerializer(data=request.data)
        body.is_valid(raise_exception=True)
        action = body.validated_data['action']
        if not may_do(role_of(device, request.user), action):
            return Response({'error': 'Your control of this device does not allow this.'}, status=status.HTTP_403_FORBIDDEN)
        if not device.is_online:
            return Response({'error': 'This device is not connected.'}, status=status.HTTP_409_CONFLICT)
        track = body.validated_data.get('track') if action == 'play_track' else None
        send_command(device, action, dict(track) if track else None, request.user)
        return Response({'status': 'sent'}, status=status.HTTP_202_ACCEPTED)
