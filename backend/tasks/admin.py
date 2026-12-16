"""
Django Admin configuration for tasks app.
"""
from django.contrib import admin
from .models import Category, Task, Reminder


class ReminderInline(admin.TabularInline):
    model = Reminder
    extra = 1


@admin.register(Category)
class CategoryAdmin(admin.ModelAdmin):
    list_display = ['name', 'user', 'icon_name', 'color_hex', 'is_default']
    search_fields = ['name', 'user__email', 'user__name']
    list_filter = ['is_default']


@admin.register(Task)
class TaskAdmin(admin.ModelAdmin):
    list_display = ['title', 'user', 'due_date', 'priority', 'category', 'is_completed', 'has_reminder']
    search_fields = ['title', 'description', 'notes', 'user__email', 'user__name']
    list_filter = ['is_completed', 'priority', 'reminder_type', 'has_reminder', 'due_date']
    inlines = [ReminderInline]
    readonly_fields = ['created_at', 'updated_at']


@admin.register(Reminder)
class ReminderAdmin(admin.ModelAdmin):
    list_display = ['task', 'scheduled_time', 'reminder_type', 'is_enabled', 'voice_enabled']
    search_fields = ['task__title', 'task__user__email']
    list_filter = ['is_enabled', 'voice_enabled', 'reminder_type', 'scheduled_time']
