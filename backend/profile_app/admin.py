"""
Django Admin configuration for profile_app.
"""
from django.contrib import admin
from .models import UserProfile, ThemePreference, AppSettings


@admin.register(UserProfile)
class UserProfileAdmin(admin.ModelAdmin):
    list_display = ['user', 'timezone', 'language', 'time_format', 'date_format', 'week_starts_on']
    search_fields = ['user__email', 'user__name', 'bio']
    list_filter = ['language', 'time_format', 'week_starts_on']
    readonly_fields = ['created_at', 'updated_at']


@admin.register(ThemePreference)
class ThemePreferenceAdmin(admin.ModelAdmin):
    list_display = ['user', 'mode', 'accent_color', 'font_size', 'use_material_you']
    search_fields = ['user__email', 'user__name']
    list_filter = ['mode', 'font_size', 'use_material_you']
    readonly_fields = ['created_at', 'updated_at']


@admin.register(AppSettings)
class AppSettingsAdmin(admin.ModelAdmin):
    list_display = [
        'user', 'notifications_enabled', 'sound_enabled', 'vibration_enabled',
        'reminder_notifications', 'planner_notifications', 'ai_suggestions_enabled',
        'auto_schedule_enabled', 'cloud_sync_enabled'
    ]
    search_fields = ['user__email', 'user__name']
    list_filter = [
        'notifications_enabled', 'reminder_notifications', 'planner_notifications',
        'ai_suggestions_enabled', 'auto_schedule_enabled', 'cloud_sync_enabled'
    ]
    readonly_fields = ['created_at', 'updated_at']
