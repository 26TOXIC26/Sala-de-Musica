from rest_framework import status, views, permissions, serializers
from rest_framework.response import Response
from rest_framework.throttling import ScopedRateThrottle
from rest_framework_simplejwt.tokens import RefreshToken
from drf_spectacular.utils import extend_schema, inline_serializer, OpenApiParameter
from django.db import transaction
from django.utils import timezone
from .models import User, EmailVerificationToken, PasswordResetToken, SocialAccount
from .serializers import (
    RegisterSerializer, LoginSerializer, VerifyEmailSerializer,
    ForgotPasswordSerializer, ResetPasswordSerializer, SocialAuthSerializer,
    UserSummarySerializer, LogoutSerializer, ResendVerificationSerializer,
    ChangePasswordSerializer
)
from .services import (
    send_verification_email, send_password_reset_email,
    verify_google_token, verify_facebook_token, end_every_login
)
from core.api_docs import ErrorAnswer, MessageAnswer, TokensAnswer

# When the mail server cannot be reached (it is off, or it does not answer in EMAIL_TIMEOUT
# seconds), sending raises an OSError (the errors of smtplib are OSErrors too): gap G17.
MAIL_DOWN = 'The email could not be sent. Try again in a moment.'

# The answers that the views below write by hand, for the API docs (Swagger) only.
LOGIN_ANSWER = inline_serializer('LoginAnswer', {
    'tokens': TokensAnswer(),
    'user': UserSummarySerializer(),
})
VERIFIED_ANSWER = inline_serializer('VerifiedAnswer', {
    'message': serializers.CharField(),
    'tokens': TokensAnswer(),
    'user': UserSummarySerializer(),
})

def get_tokens_for_user(user):
    refresh = RefreshToken.for_user(user)
    return {
        'refresh': str(refresh),
        'access': str(refresh.access_token),
    }

@extend_schema(tags=['Authentication'])
class RegisterView(views.APIView):
    permission_classes = [permissions.AllowAny]
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = 'register'

    @extend_schema(
        request=RegisterSerializer,
        responses={
            201: inline_serializer('RegisterAnswer', {
                'message': serializers.CharField(),
                'user': UserSummarySerializer(),
            }),
            503: ErrorAnswer,
        },
    )
    def post(self, request):
        serializer = RegisterSerializer(data=request.data)
        if serializer.is_valid():
            try:
                # The account and its email go together (gap G17): when the email cannot be sent,
                # the account is not kept, so the next try is not told that it already exists.
                with transaction.atomic():
                    user = serializer.save()
                    send_verification_email(user)
            except OSError:
                return Response({'error': MAIL_DOWN}, status=status.HTTP_503_SERVICE_UNAVAILABLE)
            return Response({
                'message': 'Registration successful. A verification email has been sent.',
                'user': UserSummarySerializer(user).data
            }, status=status.HTTP_201_CREATED)
        return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)

@extend_schema(tags=['Authentication'])
class VerifyEmailView(views.APIView):
    permission_classes = [permissions.AllowAny]

    def _verify(self, token_str):
        if not token_str:
            return Response({'error': 'Token is required.'}, status=status.HTTP_400_BAD_REQUEST)
        try:
            token_obj = EmailVerificationToken.objects.get(token=token_str)
            if token_obj.is_expired():
                return Response({'error': 'Verification token has expired.'}, status=status.HTTP_400_BAD_REQUEST)

            user = token_obj.user
            user.is_email_verified = True
            user.save(update_fields=['is_email_verified'])
            token_obj.delete()

            tokens = get_tokens_for_user(user)
            return Response({
                'message': 'Email successfully verified.',
                'tokens': tokens,
                'user': UserSummarySerializer(user).data
            }, status=status.HTTP_200_OK)
        except EmailVerificationToken.DoesNotExist:
            return Response({'error': 'Invalid verification token.'}, status=status.HTTP_400_BAD_REQUEST)

    @extend_schema(request=VerifyEmailSerializer, responses={200: VERIFIED_ANSWER})
    def post(self, request):
        token_str = request.data.get('token')
        return self._verify(token_str)

    @extend_schema(
        parameters=[OpenApiParameter('token', str, OpenApiParameter.QUERY, required=True,
                                     description='The token of the email.')],
        responses={200: VERIFIED_ANSWER},
    )
    def get(self, request):
        token_str = request.query_params.get('token')
        return self._verify(token_str)

@extend_schema(tags=['Authentication'])
class LoginView(views.APIView):
    permission_classes = [permissions.AllowAny]
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = 'login'

    @extend_schema(
        request=LoginSerializer,
        responses={
            200: LOGIN_ANSWER,
            401: ErrorAnswer,
            403: inline_serializer('NotVerifiedAnswer', {
                'error': serializers.CharField(),
                'needs_verification': serializers.BooleanField(),
            }),
        },
    )
    def post(self, request):
        serializer = LoginSerializer(data=request.data)
        if not serializer.is_valid():
            return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)

        email = serializer.validated_data['email']
        password = serializer.validated_data['password']

        user = User.objects.find_by_email(email)
        if user is None:
            return Response({'error': 'Invalid email or password.'}, status=status.HTTP_401_UNAUTHORIZED)

        if not user.check_password(password):
            return Response({'error': 'Invalid email or password.'}, status=status.HTTP_401_UNAUTHORIZED)

        if not user.is_email_verified:
            return Response({
                'error': 'Email is not verified. Please check your inbox (Mailhog).',
                'needs_verification': True
            }, status=status.HTTP_403_FORBIDDEN)

        tokens = get_tokens_for_user(user)
        return Response({
            'tokens': tokens,
            'user': UserSummarySerializer(user).data
        }, status=status.HTTP_200_OK)

@extend_schema(tags=['Authentication'])
class ForgotPasswordView(views.APIView):
    permission_classes = [permissions.AllowAny]
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = 'forgot_password'

    @extend_schema(request=ForgotPasswordSerializer, responses={200: MessageAnswer, 503: ErrorAnswer})
    def post(self, request):
        serializer = ForgotPasswordSerializer(data=request.data)
        if serializer.is_valid():
            email = serializer.validated_data['email']
            user = User.objects.find_by_email(email)
            if user:
                try:
                    with transaction.atomic():
                        send_password_reset_email(user)
                except OSError:
                    return Response({'error': MAIL_DOWN}, status=status.HTTP_503_SERVICE_UNAVAILABLE)
            # Always return 200 to prevent user enumeration
            return Response({'message': 'If that email exists, a password reset link has been sent.'})
        return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)

@extend_schema(tags=['Authentication'])
class ResetPasswordView(views.APIView):
    permission_classes = [permissions.AllowAny]

    @extend_schema(request=ResetPasswordSerializer, responses={200: MessageAnswer})
    def post(self, request):
        serializer = ResetPasswordSerializer(data=request.data)
        if not serializer.is_valid():
            return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)

        token_str = serializer.validated_data['token']
        new_password = serializer.validated_data['new_password']

        try:
            token_obj = PasswordResetToken.objects.get(token=token_str)
            if token_obj.is_expired():
                return Response({'error': 'Password reset token expired.'}, status=status.HTTP_400_BAD_REQUEST)

            user = token_obj.user
            user.set_password(new_password)
            user.save(update_fields=['password'])
            token_obj.delete()
            # A new password ends every login of the user (gap G19).
            end_every_login(user)

            return Response({'message': 'Password has been successfully reset.'}, status=status.HTTP_200_OK)
        except PasswordResetToken.DoesNotExist:
            return Response({'error': 'Invalid reset token.'}, status=status.HTTP_400_BAD_REQUEST)

@extend_schema(tags=['Authentication'])
class SocialAuthView(views.APIView):
    """
    Authenticate or register user via Google ID Token or Facebook Access Token.
    Links social account if email already exists.
    """
    permission_classes = [permissions.AllowAny]

    @extend_schema(
        request=SocialAuthSerializer,
        # Signed out: `tokens` and `user` (a login). Signed in: `message` and `user` (the
        # social account is now linked to this profile).
        responses={200: inline_serializer('SocialAnswer', {
            'tokens': TokensAnswer(required=False),
            'message': serializers.CharField(required=False),
            'user': UserSummarySerializer(),
        })},
    )
    def post(self, request):
        serializer = SocialAuthSerializer(data=request.data)
        if not serializer.is_valid():
            return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)

        provider = serializer.validated_data['provider']
        token = serializer.validated_data['token']

        profile = None
        if provider == 'google':
            profile = verify_google_token(token)
        elif provider == 'facebook':
            profile = verify_facebook_token(token)

        if not profile:
            return Response({'error': f'Failed to verify {provider} token.'}, status=status.HTTP_400_BAD_REQUEST)

        provider_user_id = profile['provider_user_id']
        email = profile.get('email')

        social_acc = SocialAccount.objects.filter(provider=provider, provider_user_id=provider_user_id).first()

        # Case A: Authenticated user is linking a social account to their existing profile
        if request.user and request.user.is_authenticated:
            if social_acc:
                if social_acc.user != request.user:
                    return Response({'error': 'This social account is already linked to another profile.'}, status=status.HTTP_400_BAD_REQUEST)
                return Response({
                    'message': f'{provider.capitalize()} account is already linked to your profile.',
                    'user': UserSummarySerializer(request.user).data
                }, status=status.HTTP_200_OK)

            SocialAccount.objects.create(
                user=request.user,
                provider=provider,
                provider_user_id=provider_user_id
            )
            return Response({
                'message': f'{provider.capitalize()} account linked successfully.',
                'user': UserSummarySerializer(request.user).data
            }, status=status.HTTP_200_OK)

        # Case B: Unauthenticated user logging in or registering via social provider
        if social_acc:
            user = social_acc.user
        else:
            if not email:
                return Response({'error': 'Social account provided no email.'}, status=status.HTTP_400_BAD_REQUEST)

            user = User.objects.find_by_email(email)
            if not user:
                # Create brand new user verified by social provider
                user = User.objects.create_user(
                    email=email,
                    display_name=profile.get('name', 'User'),
                    avatar_url=profile.get('picture'),
                    is_email_verified=True
                )
            # Link the social account
            SocialAccount.objects.create(
                user=user,
                provider=provider,
                provider_user_id=provider_user_id
            )

        tokens = get_tokens_for_user(user)
        return Response({
            'tokens': tokens,
            'user': UserSummarySerializer(user).data
        }, status=status.HTTP_200_OK)

@extend_schema(tags=['Authentication'])
class LogoutView(views.APIView):
    """
    Logout user by blacklisting their refresh token.
    Prevents token from being used to generate new access tokens.
    """
    permission_classes = [permissions.IsAuthenticated]

    @extend_schema(request=LogoutSerializer, responses={200: MessageAnswer})
    def post(self, request):
        serializer = LogoutSerializer(data=request.data)
        if not serializer.is_valid():
            return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)

        try:
            refresh_token = serializer.validated_data['refresh']
            token = RefreshToken(refresh_token)
            token.blacklist()
            return Response({'message': 'Logged out successfully.'}, status=status.HTTP_200_OK)
        except Exception:
            return Response({'error': 'Invalid or expired refresh token.'}, status=status.HTTP_400_BAD_REQUEST)

@extend_schema(tags=['Authentication'])
class ResendVerificationView(views.APIView):
    """
    Resend verification email to unverified user.
    """
    permission_classes = [permissions.AllowAny]
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = 'resend_verification'

    @extend_schema(request=ResendVerificationSerializer, responses={200: MessageAnswer, 503: ErrorAnswer})
    def post(self, request):
        serializer = ResendVerificationSerializer(data=request.data)
        if not serializer.is_valid():
            return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)

        email = serializer.validated_data['email']
        user = User.objects.find_by_email(email)
        if user and not user.is_email_verified:
            try:
                # The old link is kept when the new email cannot be sent.
                with transaction.atomic():
                    EmailVerificationToken.objects.filter(user=user).delete()
                    send_verification_email(user)
            except OSError:
                return Response({'error': MAIL_DOWN}, status=status.HTTP_503_SERVICE_UNAVAILABLE)

        return Response({
            'message': 'If an unverified account exists with that email, a verification link has been sent.'
        }, status=status.HTTP_200_OK)

@extend_schema(tags=['Authentication'])
class ChangePasswordView(views.APIView):
    """
    Change password for an authenticated user.
    """
    permission_classes = [permissions.IsAuthenticated]
    # Somebody with a login could try current passwords without end (gap G19).
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = 'change_password'

    @extend_schema(
        request=ChangePasswordSerializer,
        # The new login of this phone: the change ended every other one.
        responses={200: inline_serializer('PasswordChangedAnswer', {
            'message': serializers.CharField(),
            'tokens': TokensAnswer(),
            'user': UserSummarySerializer(),
        })},
    )
    def post(self, request):
        serializer = ChangePasswordSerializer(data=request.data)
        if not serializer.is_valid():
            return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)

        old_password = serializer.validated_data['old_password']
        new_password = serializer.validated_data['new_password']

        if not request.user.check_password(old_password):
            return Response({'error': 'Incorrect current password.'}, status=status.HTTP_400_BAD_REQUEST)

        request.user.set_password(new_password)
        request.user.save(update_fields=['password'])
        # Every login of the user ends (gap G19): a stolen login, or a lost phone, stops here.
        # This phone gets a new login (made after, so it is not ended).
        end_every_login(request.user)
        return Response({
            'message': 'Password has been successfully updated.',
            'tokens': get_tokens_for_user(request.user),
            'user': UserSummarySerializer(request.user).data,
        }, status=status.HTTP_200_OK)

@extend_schema(tags=['Authentication'])
class AuthMeView(views.APIView):
    """
    Returns current authenticated user details.
    """
    permission_classes = [permissions.IsAuthenticated]

    @extend_schema(responses={200: UserSummarySerializer})
    def get(self, request):
        return Response(UserSummarySerializer(request.user).data, status=status.HTTP_200_OK)

