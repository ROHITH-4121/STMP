"""
Django Admin configuration for planner app.
"""
from django.contrib import admin
from .models import PlannerSettings, ScheduleEntry, Habit


@admin.register(PlannerSettings)
class PlannerSettingsAdmin(admin.ModelAdmin):
    list_display = ['user', 'wake_time', 'sleep_time', 'work_start_time', 'work_end_time', 'focus_duration']
    search_fields = ['user__email', 'user__name']


@admin.register(ScheduleEntry)
class ScheduleEntryAdmin(admin.ModelAdmin):
    list_display = ['title', 'user', 'start_time', 'end_time', 'category', 'entry_type', 'is_completed']
    search_fields = ['title', 'user__email', 'user__name', 'category', 'entry_type']
    list_filter = ['is_completed', 'category', 'entry_type', 'start_time']
    readonly_fields = ['created_at', 'updated_at']


@admin.register(Habit)
class HabitAdmin(admin.ModelAdmin):
    list_display = ['title', 'user', 'category', 'target_minutes', 'completed_streak_days', 'is_completed_today']
    search_fields = ['title', 'user__email', 'user__name', 'category']
    list_filter = ['is_completed_today', 'category']
    readonly_fields = ['created_at', 'updated_at']
