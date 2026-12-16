"""
Serializers for authentication endpoints.
"""
import secrets
from django.utils import timezone
from django.core.mail import send_mail
from datetime import timedelta
from django.contrib.auth import authenticate
from django.contrib.auth.password_validation import validate_password
from rest_framework import serializers
from rest_framework_simplejwt.tokens import RefreshToken

from .models import CustomUser, PasswordResetToken, EmailVerificationToken


# ─────────────────────────────────────────────────────────────────────────────
# Registration
# ─────────────────────────────────────────────────────────────────────────────
class RegisterSerializer(serializers.ModelSerializer):
    password = serializers.CharField(
        write_only=True,
        required=True,
        validators=[validate_password],
        style={'input_type': 'password'},
    )
    password_confirm = serializers.CharField(
        write_only=True,
        required=True,
        style={'input_type': 'password'},
    )

    class Meta:
        model = CustomUser
        fields = ('name', 'email', 'password', 'password_confirm')

    def validate_email(self, value):
        if CustomUser.objects.filter(email__iexact=value).exists():
            raise serializers.ValidationError('A user with this email already exists.')
        return value.lower()

    def validate(self, attrs):
        if attrs['password'] != attrs['password_confirm']:
            raise serializers.ValidationError({'password': 'Passwords do not match.'})
        return attrs

    def create(self, validated_data):
        validated_data.pop('password_confirm')
        user = CustomUser.objects.create_user(**validated_data)
        # Automatically create profile on registration
        self._create_user_defaults(user)
        return user

    def _create_user_defaults(self, user):
        """Create default profile, theme and settings for new users."""
        from profile_app.models import UserProfile, ThemePreference, AppSettings
        UserProfile.objects.get_or_create(user=user)
        ThemePreference.objects.get_or_create(user=user)
        AppSettings.objects.get_or_create(user=user)


# ─────────────────────────────────────────────────────────────────────────────
# Login
# ─────────────────────────────────────────────────────────────────────────────
class LoginSerializer(serializers.Serializer):
    email = serializers.EmailField()
    password = serializers.CharField(
        write_only=True,
        style={'input_type': 'password'},
    )

    def validate(self, attrs):
        email = attrs.get('email', '').lower()
        password = attrs.get('password', '')

        user = authenticate(
            request=self.context.get('request'),
            username=email,
            password=password,
        )

        if not user:
            raise serializers.ValidationError(
                {'detail': 'Invalid email or password. Please try again.'}
            )

        if not user.is_active:
            raise serializers.ValidationError(
                {'detail': 'This account has been deactivated.'}
            )

        attrs['user'] = user
        return attrs


# ─────────────────────────────────────────────────────────────────────────────
# Token Response
# ─────────────────────────────────────────────────────────────────────────────
class TokenResponseSerializer(serializers.Serializer):
    access = serializers.CharField(read_only=True)
    refresh = serializers.CharField(read_only=True)
    user = serializers.SerializerMethodField()

    def get_user(self, obj):
        user = obj.get('user')
        if user:
            return {
                'id': str(user.id),
                'name': user.name,
                'email': user.email,
                'is_verified': user.is_verified,
            }
        return None


# ─────────────────────────────────────────────────────────────────────────────
# Password Change
# ─────────────────────────────────────────────────────────────────────────────
class ChangePasswordSerializer(serializers.Serializer):
    old_password = serializers.CharField(
        write_only=True,
        style={'input_type': 'password'},
    )
    new_password = serializers.CharField(
        write_only=True,
        validators=[validate_password],
        style={'input_type': 'password'},
    )
    new_password_confirm = serializers.CharField(
        write_only=True,
        style={'input_type': 'password'},
    )

    def validate_old_password(self, value):
        user = self.context['request'].user
        if not user.check_password(value):
            raise serializers.ValidationError('Current password is incorrect.')
        return value

    def validate(self, attrs):
        if attrs['new_password'] != attrs['new_password_confirm']:
            raise serializers.ValidationError({'new_password': 'New passwords do not match.'})
        return attrs

    def save(self):
        user = self.context['request'].user
        user.set_password(self.validated_data['new_password'])
        user.save()
        return user


# ─────────────────────────────────────────────────────────────────────────────
# Password Reset
# ─────────────────────────────────────────────────────────────────────────────
class ForgotPasswordSerializer(serializers.Serializer):
    email = serializers.EmailField()

    def validate_email(self, value):
        return value.lower()

    def save(self):
        email = self.validated_data['email']
        try:
            user = CustomUser.objects.get(email=email)
        except CustomUser.DoesNotExist:
            # Security: don't reveal if email exists
            return None

        # Invalidate old tokens
        PasswordResetToken.objects.filter(user=user, is_used=False).update(is_used=True)

        # Use a short, easy-to-enter OTP while avoiding collisions with stored
        # reset codes because the existing database column is unique.
        token = None
        for _ in range(20):
            candidate = f'{secrets.randbelow(1_000_000):06d}'
            if not PasswordResetToken.objects.filter(token=candidate).exists():
                token = candidate
                break
        if token is None:
            raise serializers.ValidationError({
                'email': 'Could not create a reset code. Please try again later.'
            })

        reset_token = PasswordResetToken.objects.create(
            user=user,
            token=token,
            expires_at=timezone.now() + timedelta(minutes=10),
        )
        try:
            send_mail(
                subject='Your Smart Task Manager Pro reset code',
                message=(
                    f'Hello {user.name},\n\n'
                    f'Your six-digit password reset code is: {token}\n\n'
                    'Enter this code in the app to choose a new password. '
                    'It expires in 10 minutes. If you did not request this, '
                    'you can ignore this email.'
                ),
                from_email=None,
                recipient_list=[user.email],
                fail_silently=False,
            )
        except Exception as exc:
            reset_token.is_used = True
            reset_token.save(update_fields=['is_used'])
            raise serializers.ValidationError({
                'email': 'We could not reach the email server to send your reset code. '
                         'Please try again later or contact support.'
            }) from exc
        return user


class PasswordResetConfirmSerializer(serializers.Serializer):
    token = serializers.RegexField(regex=r'^\d{6}$')
    new_password = serializers.CharField(validators=[validate_password])
    new_password_confirm = serializers.CharField()

    def validate(self, attrs):
        if attrs['new_password'] != attrs['new_password_confirm']:
            raise serializers.ValidationError({'new_password': 'Passwords do not match.'})

        try:
            reset_token = PasswordResetToken.objects.get(
                token=attrs['token'],
                is_used=False,
            )
        except PasswordResetToken.DoesNotExist:
            raise serializers.ValidationError({'token': 'Invalid or expired reset token.'})

        if not reset_token.is_valid:
            raise serializers.ValidationError({'token': 'This reset token has expired.'})

        attrs['reset_token'] = reset_token
        return attrs

    def save(self):
        reset_token = self.validated_data['reset_token']
        user = reset_token.user
        user.set_password(self.validated_data['new_password'])
        user.save()
        reset_token.is_used = True
        reset_token.save()
        return user


# ─────────────────────────────────────────────────────────────────────────────
# Logout
# ─────────────────────────────────────────────────────────────────────────────
class LogoutSerializer(serializers.Serializer):
    refresh = serializers.CharField()

    def validate(self, attrs):
        self.token = attrs['refresh']
        return attrs

    def save(self):
        try:
            RefreshToken(self.token).blacklist()
        except Exception:
            raise serializers.ValidationError({'refresh': 'Invalid or already blacklisted token.'})
