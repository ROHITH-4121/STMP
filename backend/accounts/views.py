"""
Authentication views for Smart Task Manager Pro.
Endpoints match Flutter's ApiEndpoints exactly.
"""
from django.utils import timezone
from django.conf import settings
from django.db import transaction
from django.contrib.auth import get_user_model
from google.auth.transport import requests as google_requests
from google.oauth2 import id_token
from rest_framework import status
from rest_framework.views import APIView
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.throttling import ScopedRateThrottle
from rest_framework.response import Response
from rest_framework_simplejwt.tokens import RefreshToken
from rest_framework_simplejwt.views import TokenRefreshView
from drf_spectacular.utils import extend_schema, OpenApiResponse

from common.exceptions import APISuccess
from .serializers import (
    RegisterSerializer,
    LoginSerializer,
    ChangePasswordSerializer,
    ForgotPasswordSerializer,
    PasswordResetConfirmSerializer,
    LogoutSerializer,
)


# ─────────────────────────────────────────────────────────────────────────────
# Register  →  POST /api/v1/auth/register/
# ─────────────────────────────────────────────────────────────────────────────
class RegisterView(APIView):
    permission_classes = [AllowAny]

    @extend_schema(
        tags=['auth'],
        request=RegisterSerializer,
        summary='Register a new user',
        description='Creates a new user account and returns JWT tokens.',
    )
    def post(self, request):
        serializer = RegisterSerializer(data=request.data, context={'request': request})
        serializer.is_valid(raise_exception=True)
        user = serializer.save()

        refresh = RefreshToken.for_user(user)
        return Response(
            {
                'success': True,
                'message': 'Account created successfully.',
                'data': {
                    'user': {
                        'id': str(user.id),
                        'name': user.name,
                        'email': user.email,
                        'is_verified': user.is_verified,
                    },
                    'tokens': {
                        'access': str(refresh.access_token),
                        'refresh': str(refresh),
                    },
                },
            },
            status=status.HTTP_201_CREATED,
        )


# ─────────────────────────────────────────────────────────────────────────────
# Login  →  POST /api/v1/auth/login/
# ─────────────────────────────────────────────────────────────────────────────
class LoginView(APIView):
    permission_classes = [AllowAny]

    @extend_schema(
        tags=['auth'],
        request=LoginSerializer,
        summary='Login with email and password',
        description='Authenticates user and returns JWT access/refresh tokens.',
    )
    def post(self, request):
        serializer = LoginSerializer(data=request.data, context={'request': request})
        serializer.is_valid(raise_exception=True)
        user = serializer.validated_data['user']

        # Update last login IP
        ip = _get_client_ip(request)
        if ip:
            user.last_login_ip = ip
        user.last_login = timezone.now()
        user.save(update_fields=['last_login', 'last_login_ip'])

        refresh = RefreshToken.for_user(user)
        return Response(
            {
                'success': True,
                'message': 'Login successful.',
                'data': {
                    'user': {
                        'id': str(user.id),
                        'name': user.name,
                        'email': user.email,
                        'is_verified': user.is_verified,
                    },
                    'tokens': {
                        'access': str(refresh.access_token),
                        'refresh': str(refresh),
                    },
                },
            },
            status=status.HTTP_200_OK,
        )


class GoogleLoginView(APIView):
    """Verify a Google ID token and issue the app's normal JWT session."""
    permission_classes = [AllowAny]

    @extend_schema(tags=['auth'], summary='Sign in with Google')
    def post(self, request):
        token = request.data.get('id_token')
        audience = getattr(settings, 'GOOGLE_OAUTH_CLIENT_ID', '')
        if not audience:
            return Response(
                {'success': False, 'message': 'Google sign-in is not configured on the server.'},
                status=status.HTTP_503_SERVICE_UNAVAILABLE,
            )
        if not isinstance(token, str) or not token:
            return Response(
                {'success': False, 'message': 'A Google ID token is required.'},
                status=status.HTTP_400_BAD_REQUEST,
            )
        try:
            claims = id_token.verify_oauth2_token(
                token, google_requests.Request(), audience=audience,
            )
        except Exception:
            return Response(
                {'success': False, 'message': 'Google ID token is invalid or expired.'},
                status=status.HTTP_401_UNAUTHORIZED,
            )

        email = str(claims.get('email', '')).strip().lower()
        if not email or claims.get('email_verified') is not True:
            return Response(
                {'success': False, 'message': 'Google account must have a verified email.'},
                status=status.HTTP_401_UNAUTHORIZED,
            )

        User = get_user_model()
        name = str(claims.get('name') or email.split('@')[0]).strip()[:255]
        with transaction.atomic():
            user, created = User.objects.get_or_create(
                email=email,
                defaults={'name': name, 'is_verified': True},
            )
            if not user.is_active:
                return Response(
                    {'success': False, 'message': 'This account has been deactivated.'},
                    status=status.HTTP_403_FORBIDDEN,
                )
            update_fields = []
            if not user.is_verified:
                user.is_verified = True
                update_fields.append('is_verified')
            if created:
                user.set_unusable_password()
                update_fields.append('password')
                from profile_app.models import UserProfile, ThemePreference, AppSettings
                UserProfile.objects.get_or_create(user=user)
                ThemePreference.objects.get_or_create(user=user)
                AppSettings.objects.get_or_create(user=user)
            ip = _get_client_ip(request)
            if ip:
                user.last_login_ip = ip
                update_fields.append('last_login_ip')
            user.last_login = timezone.now()
            update_fields.append('last_login')
            user.save(update_fields=update_fields)

        refresh = RefreshToken.for_user(user)
        return Response({
            'success': True,
            'message': 'Google sign-in successful.',
            'data': {
                'user': {
                    'id': str(user.id), 'name': user.name,
                    'email': user.email, 'is_verified': user.is_verified,
                },
                'tokens': {'access': str(refresh.access_token), 'refresh': str(refresh)},
            },
        }, status=status.HTTP_200_OK)


# ─────────────────────────────────────────────────────────────────────────────
# Logout  →  POST /api/v1/auth/logout/
# ─────────────────────────────────────────────────────────────────────────────
class LogoutView(APIView):
    permission_classes = [IsAuthenticated]

    @extend_schema(
        tags=['auth'],
        request=LogoutSerializer,
        summary='Logout and blacklist refresh token',
    )
    def post(self, request):
        serializer = LogoutSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return APISuccess.response(message='Logged out successfully.')


# ─────────────────────────────────────────────────────────────────────────────
# Token Refresh  →  POST /api/v1/auth/token/refresh/
# ─────────────────────────────────────────────────────────────────────────────
class CustomTokenRefreshView(TokenRefreshView):
    """Wraps simplejwt TokenRefreshView for consistent response format."""

    @extend_schema(tags=['auth'], summary='Refresh access token')
    def post(self, request, *args, **kwargs):
        response = super().post(request, *args, **kwargs)
        if response.status_code == 200:
            return Response({
                'success': True,
                'message': 'Token refreshed.',
                'data': {'tokens': response.data},
            })
        return response


# ─────────────────────────────────────────────────────────────────────────────
# Change Password  →  POST /api/v1/auth/password/change/
# ─────────────────────────────────────────────────────────────────────────────
class ChangePasswordView(APIView):
    permission_classes = [IsAuthenticated]

    @extend_schema(
        tags=['auth'],
        request=ChangePasswordSerializer,
        summary='Change password',
    )
    def post(self, request):
        serializer = ChangePasswordSerializer(data=request.data, context={'request': request})
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return APISuccess.response(message='Password changed successfully.')


# ─────────────────────────────────────────────────────────────────────────────
# Forgot Password  →  POST /api/v1/auth/password/reset/
# ─────────────────────────────────────────────────────────────────────────────
class ForgotPasswordView(APIView):
    permission_classes = [AllowAny]
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = 'password_reset_request'

    @extend_schema(
        tags=['auth'],
        request=ForgotPasswordSerializer,
        summary='Request password reset',
        description='Sends a password reset link to the provided email.',
    )
    def post(self, request):
        serializer = ForgotPasswordSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        # Always return success to prevent email enumeration
        return APISuccess.response(
            message='If the email exists, a password reset link has been sent.'
        )


# ─────────────────────────────────────────────────────────────────────────────
# Password Reset Confirm  →  POST /api/v1/auth/password/reset/confirm/
# ─────────────────────────────────────────────────────────────────────────────
class PasswordResetConfirmView(APIView):
    permission_classes = [AllowAny]
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = 'password_reset_confirm'

    @extend_schema(
        tags=['auth'],
        request=PasswordResetConfirmSerializer,
        summary='Confirm password reset with token',
    )
    def post(self, request):
        serializer = PasswordResetConfirmSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return APISuccess.response(message='Password reset successfully. Please login.')


# ─────────────────────────────────────────────────────────────────────────────
# Delete Account  →  DELETE /api/v1/auth/delete/
# ─────────────────────────────────────────────────────────────────────────────
class DeleteAccountView(APIView):
    permission_classes = [IsAuthenticated]

    @extend_schema(
        tags=['auth'],
        summary='Delete user account permanently',
    )
    def delete(self, request):
        user = request.user
        user.delete()
        return APISuccess.deleted(message='Account deleted permanently.')


# ─────────────────────────────────────────────────────────────────────────────
# Helper
# ─────────────────────────────────────────────────────────────────────────────
def _get_client_ip(request):
    x_forwarded_for = request.META.get('HTTP_X_FORWARDED_FOR')
    if x_forwarded_for:
        return x_forwarded_for.split(',')[0].strip()
    return request.META.get('REMOTE_ADDR')
