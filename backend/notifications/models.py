"""
Database models for notifications.
"""
from django.db import models
from django.conf import settings
from common.models import TimeStampedModel


class Notification(models.Model):
    """
    Notification log / scheduled notifications.
    Maps to NotificationModel in Flutter.
    Uses BigAutoField (integer) as primary key to match Flutter's final int id requirement.
    """
    NOTIFICATION_TYPE_CHOICES = [
        ('instant', 'Instant'),
        ('scheduled', 'Scheduled'),
        ('reminder', 'Reminder'),
        ('planner', 'Planner'),
    ]

    id = models.BigAutoField(primary_key=True)
    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='notifications',
    )
    title = models.CharField(max_length=255)
    body = models.TextField()
    scheduled_at = models.DateTimeField(null=True, blank=True, db_index=True)
    notif_type = models.CharField(
        max_length=20,
        choices=NOTIFICATION_TYPE_CHOICES,
        default='instant',
    )
    task_relation = models.ForeignKey(
        'tasks.Task',
        on_delete=models.SET_NULL,
        related_name='notifications',
        null=True,
        blank=True
    )
    task_id_str = models.CharField(max_length=100, null=True, blank=True)
    is_delivered = models.BooleanField(default=False, db_index=True)
    is_read = models.BooleanField(default=False, db_index=True)
    created_at = models.DateTimeField(auto_now_add=True, db_index=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = 'notifications'
        verbose_name = 'Notification'
        verbose_name_plural = 'Notifications'
        ordering = ['-created_at']

    def __str__(self):
        return f"{self.title} - {self.user.email}"


class FCMToken(TimeStampedModel):
    """
    Firebase Cloud Messaging registration tokens for push notifications.
    """
    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='fcm_tokens',
    )
    token = models.TextField(unique=True)
    device_id = models.CharField(max_length=255, null=True, blank=True)
    platform = models.CharField(max_length=50, null=True, blank=True, help_text="e.g. android, ios, web")

    class Meta:
        db_table = 'fcm_tokens'
        verbose_name = 'FCM Token'
        verbose_name_plural = 'FCM Tokens'

    def __str__(self):
        return f"FCMToken({self.user.email}, {self.platform})"
