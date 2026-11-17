from django.contrib import admin
from .models import User, EmailVerificationToken, PasswordResetToken, SocialAccount, VerificationWait

@admin.register(User)
class UserAdmin(admin.ModelAdmin):
    list_display = ('email', 'display_name', 'plan', 'is_email_verified', 'is_staff', 'date_joined')
    list_filter = ('plan', 'is_email_verified', 'is_staff')
    search_fields = ('email', 'display_name')
    # A photo comes only through the upload of the app, which checks it and draws it again (mini phase 8.8).
    readonly_fields = ('avatar',)

@admin.register(EmailVerificationToken)
class EmailVerificationTokenAdmin(admin.ModelAdmin):
    list_display = ('user', 'token', 'expires_at', 'created_at')

@admin.register(VerificationWait)
class VerificationWaitAdmin(admin.ModelAdmin):
    # The secret itself is not listed: it only lives in the app that waits.
    list_display = ('user', 'expires_at', 'created_at')

@admin.register(PasswordResetToken)
class PasswordResetTokenAdmin(admin.ModelAdmin):
    list_display = ('user', 'token', 'expires_at', 'created_at')

@admin.register(SocialAccount)
class SocialAccountAdmin(admin.ModelAdmin):
    list_display = ('user', 'provider', 'provider_user_id', 'created_at')
