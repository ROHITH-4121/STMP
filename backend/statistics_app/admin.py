"""
Django Admin configuration for statistics_app app.
"""
from django.contrib import admin
from .models import DailyStatistics, ProductivityReport, ActivityLog


@admin.register(DailyStatistics)
class DailyStatisticsAdmin(admin.ModelAdmin):
    list_display = ['user', 'date', 'productivity_score', 'tasks_completed', 'pending_tasks', 'focus_minutes', 'water_intake_ml']
    search_fields = ['user__email', 'user__name', 'date']
    list_filter = ['date', 'productivity_score']
    readonly_fields = ['created_at', 'updated_at']


@admin.register(ProductivityReport)
class ProductivityReportAdmin(admin.ModelAdmin):
    list_display = ['user', 'period', 'start_date', 'end_date']
    search_fields = ['user__email', 'user__name', 'period']
    list_filter = ['period', 'start_date', 'end_date']
    readonly_fields = ['created_at', 'updated_at']


@admin.register(ActivityLog)
class ActivityLogAdmin(admin.ModelAdmin):
    list_display = ['user', 'action', 'entity_type', 'entity_id', 'timestamp']
    search_fields = ['user__email', 'user__name', 'action', 'entity_type']
    list_filter = ['entity_type', 'timestamp']
    readonly_fields = ['timestamp']
