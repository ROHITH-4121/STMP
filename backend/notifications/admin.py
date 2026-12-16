"""
Django Admin configuration for notifications app.
"""
from django.contrib import admin
from .models import Notification, FCMToken


@admin.register(Notification)
class NotificationAdmin(admin.ModelAdmin):
    list_display = ['title', 'user', 'notif_type', 'scheduled_at', 'is_delivered', 'is_read']
    search_fields = ['title', 'body', 'user__email', 'user__name']
    list_filter = ['notif_type', 'is_delivered', 'is_read', 'scheduled_at']


@admin.register(FCMToken)
class FCMTokenAdmin(admin.ModelAdmin):
    list_display = ['user', 'platform', 'device_id', 'created_at']
    search_fields = ['user__email', 'user__name', 'token', 'device_id']
    list_filter = ['platform', 'created_at']
