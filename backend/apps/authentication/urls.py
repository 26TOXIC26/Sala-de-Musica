from django.urls import path
from rest_framework_simplejwt.views import TokenRefreshView
from .views import (
    RegisterView, VerifyEmailView, VerificationStatusView, LoginView,
    ForgotPasswordView, ResetPasswordView, SocialAuthView, LogoutView,
    ResendVerificationView, ChangePasswordView, AuthMeView
)

urlpatterns = [
    path('register/', RegisterView.as_view(), name='auth-register'),
    path('verify-email/', VerifyEmailView.as_view(), name='auth-verify-email'),
    path('verification-status/', VerificationStatusView.as_view(), name='auth-verification-status'),
    path('resend-verification/', ResendVerificationView.as_view(), name='auth-resend-verification'),
    path('login/', LoginView.as_view(), name='auth-login'),
    path('refresh/', TokenRefreshView.as_view(), name='auth-token-refresh'),
    path('logout/', LogoutView.as_view(), name='auth-logout'),
    path('forgot-password/', ForgotPasswordView.as_view(), name='auth-forgot-password'),
    path('reset-password/', ResetPasswordView.as_view(), name='auth-reset-password'),
    path('change-password/', ChangePasswordView.as_view(), name='auth-change-password'),
    path('social/', SocialAuthView.as_view(), name='auth-social'),
    path('me/', AuthMeView.as_view(), name='auth-me'),
]
