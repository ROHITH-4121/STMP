"""
Serializers for profile, preferences, and settings.
"""
from rest_framework import serializers
from .models import UserProfile, ThemePreference, AppSettings


class UserProfileSerializer(serializers.ModelSerializer):
    name = serializers.CharField(source='user.name')
    email = serializers.EmailField(source='user.email', read_only=True)
    id = serializers.UUIDField(source='user.id', read_only=True)
    is_verified = serializers.BooleanField(source='user.is_verified', read_only=True)
    avatar_url = serializers.SerializerMethodField()

    class Meta:
        model = UserProfile
        fields = [
            'id', 'name', 'email', 'is_verified',
            'avatar', 'avatar_url', 'bio',
            'timezone', 'language',
            'time_format', 'date_format', 'week_starts_on',
            'created_at', 'updated_at',
        ]
        read_only_fields = ['id', 'email', 'is_verified', 'avatar_url', 'created_at', 'updated_at']
        extra_kwargs = {'avatar': {'write_only': True, 'required': False}}

    def get_avatar_url(self, obj):
        request = self.context.get('request')
        if obj.avatar and request:
            return request.build_absolute_uri(obj.avatar.url)
        return None

    def update(self, instance, validated_data):
        user_data = validated_data.pop('user', {})
        # Update user name if provided
        if 'name' in user_data:
            instance.user.name = user_data['name']
            instance.user.save(update_fields=['name'])
        return super().update(instance, validated_data)


class ProfilePictureSerializer(serializers.ModelSerializer):
    class Meta:
        model = UserProfile
        fields = ['avatar']

    def validate_avatar(self, value):
        if value.size > 5 * 1024 * 1024:  # 5MB limit
            raise serializers.ValidationError('Avatar file size must be less than 5MB.')
        if not value.content_type.startswith('image/'):
            raise serializers.ValidationError('Only image files are allowed.')
        return value


class ThemePreferenceSerializer(serializers.ModelSerializer):
    class Meta:
        model = ThemePreference
        fields = ['mode', 'accent_color', 'font_size', 'use_material_you', 'updated_at']
        read_only_fields = ['updated_at']

    def validate_accent_color(self, value):
        if not value.startswith('#') or len(value) not in (4, 7):
            raise serializers.ValidationError('Color must be a valid hex code (e.g. #6C63FF).')
        return value


class AppSettingsSerializer(serializers.ModelSerializer):
    class Meta:
        model = AppSettings
        fields = [
            'notifications_enabled', 'sound_enabled', 'vibration_enabled',
            'reminder_notifications', 'planner_notifications',
            'ai_suggestions_enabled', 'auto_schedule_enabled',
            'analytics_enabled', 'crash_reports_enabled', 'cloud_sync_enabled',
            'show_completed_tasks', 'default_task_view',
            'updated_at',
        ]
        read_only_fields = ['updated_at']
