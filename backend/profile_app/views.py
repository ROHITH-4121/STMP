"""
Profile app views — /api/v1/profile/ and /api/v1/settings/
"""
from rest_framework.views import APIView
from rest_framework.permissions import IsAuthenticated
from rest_framework.parsers import MultiPartParser, FormParser, JSONParser
from drf_spectacular.utils import extend_schema

from common.exceptions import APISuccess
from .models import UserProfile, ThemePreference, AppSettings
from .serializers import (
    UserProfileSerializer,
    ProfilePictureSerializer,
    ThemePreferenceSerializer,
    AppSettingsSerializer,
)


# ─────────────────────────────────────────────────────────────────────────────
# Profile  →  GET/PUT/PATCH /api/v1/profile/
# ─────────────────────────────────────────────────────────────────────────────
class ProfileView(APIView):
    permission_classes = [IsAuthenticated]

    def _get_profile(self, user):
        profile, _ = UserProfile.objects.get_or_create(user=user)
        return profile

    @extend_schema(tags=['profile'], summary='Get user profile')
    def get(self, request):
        profile = self._get_profile(request.user)
        serializer = UserProfileSerializer(profile, context={'request': request})
        return APISuccess.response(data=serializer.data)

    @extend_schema(tags=['profile'], summary='Update user profile', request=UserProfileSerializer)
    def put(self, request):
        profile = self._get_profile(request.user)
        serializer = UserProfileSerializer(
            profile, data=request.data, context={'request': request}
        )
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return APISuccess.response(data=serializer.data, message='Profile updated.')

    @extend_schema(tags=['profile'], summary='Partially update user profile', request=UserProfileSerializer)
    def patch(self, request):
        profile = self._get_profile(request.user)
        serializer = UserProfileSerializer(
            profile, data=request.data, partial=True, context={'request': request}
        )
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return APISuccess.response(data=serializer.data, message='Profile updated.')


# ─────────────────────────────────────────────────────────────────────────────
# Profile Picture  →  POST /api/v1/profile/picture/
# ─────────────────────────────────────────────────────────────────────────────
class ProfilePictureView(APIView):
    permission_classes = [IsAuthenticated]
    parser_classes = [MultiPartParser, FormParser]

    @extend_schema(tags=['profile'], summary='Upload profile picture', request=ProfilePictureSerializer)
    def post(self, request):
        profile, _ = UserProfile.objects.get_or_create(user=request.user)
        serializer = ProfilePictureSerializer(
            profile, data=request.data, context={'request': request}
        )
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return APISuccess.response(
            data={'avatar_url': profile.avatar_url},
            message='Profile picture updated.'
        )

    @extend_schema(tags=['profile'], summary='Delete profile picture')
    def delete(self, request):
        profile, _ = UserProfile.objects.get_or_create(user=request.user)
        if profile.avatar:
            profile.avatar.delete(save=False)
            profile.avatar = None
            profile.save()
        return APISuccess.response(message='Profile picture removed.')


# ─────────────────────────────────────────────────────────────────────────────
# Preferences (Theme)  →  GET/PUT/PATCH /api/v1/profile/preferences/
# ─────────────────────────────────────────────────────────────────────────────
class PreferencesView(APIView):
    permission_classes = [IsAuthenticated]

    def _get_theme(self, user):
        theme, _ = ThemePreference.objects.get_or_create(user=user)
        return theme

    @extend_schema(tags=['profile'], summary='Get theme preferences')
    def get(self, request):
        theme = self._get_theme(request.user)
        serializer = ThemePreferenceSerializer(theme)
        return APISuccess.response(data=serializer.data)

    @extend_schema(tags=['profile'], summary='Update theme preferences', request=ThemePreferenceSerializer)
    def put(self, request):
        theme = self._get_theme(request.user)
        serializer = ThemePreferenceSerializer(theme, data=request.data)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return APISuccess.response(data=serializer.data, message='Preferences updated.')

    @extend_schema(tags=['profile'], summary='Partially update theme preferences', request=ThemePreferenceSerializer)
    def patch(self, request):
        theme = self._get_theme(request.user)
        serializer = ThemePreferenceSerializer(theme, data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return APISuccess.response(data=serializer.data, message='Preferences updated.')


# ─────────────────────────────────────────────────────────────────────────────
# App Settings  →  GET/PUT/PATCH /api/v1/settings/
# ─────────────────────────────────────────────────────────────────────────────
class AppSettingsView(APIView):
    permission_classes = [IsAuthenticated]

    def _get_settings(self, user):
        settings_obj, _ = AppSettings.objects.get_or_create(user=user)
        return settings_obj

    @extend_schema(tags=['settings'], summary='Get app settings')
    def get(self, request):
        settings_obj = self._get_settings(request.user)
        serializer = AppSettingsSerializer(settings_obj)
        return APISuccess.response(data=serializer.data)

    @extend_schema(tags=['settings'], summary='Update app settings', request=AppSettingsSerializer)
    def put(self, request):
        settings_obj = self._get_settings(request.user)
        serializer = AppSettingsSerializer(settings_obj, data=request.data)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return APISuccess.response(data=serializer.data, message='Settings updated.')

    @extend_schema(tags=['settings'], summary='Partially update app settings', request=AppSettingsSerializer)
    def patch(self, request):
        settings_obj = self._get_settings(request.user)
        serializer = AppSettingsSerializer(settings_obj, data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return APISuccess.response(data=serializer.data, message='Settings updated.')
