"""
Database models for productivity statistics, analytics reports, and activity logging.
"""
import uuid
from django.db import models
from django.conf import settings
from common.models import TimeStampedModel


class DailyStatistics(TimeStampedModel):
    """
    Daily productivity stats mapping directly to StatisticsModel in Flutter.
    """
    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='daily_statistics',
    )
    date = models.DateField(db_index=True)
    productivity_score = models.IntegerField(default=0)
    tasks_completed = models.IntegerField(default=0)
    pending_tasks = models.IntegerField(default=0)
    focus_minutes = models.IntegerField(default=0)
    break_minutes = models.IntegerField(default=0)
    health_score = models.IntegerField(default=0)
    water_intake_ml = models.IntegerField(default=0)
    suggestions_json = models.JSONField(default=list, blank=True)

    class Meta:
        db_table = 'daily_statistics'
        verbose_name = 'Daily Statistics'
        verbose_name_plural = 'Daily Statistics'
        unique_together = ('user', 'date')
        ordering = ['-date']

    def __str__(self):
        return f"Stats({self.user.email}, {self.date})"


class ProductivityReport(TimeStampedModel):
    """
    Weekly or Monthly structured analytical reports.
    """
    PERIOD_CHOICES = [
        ('weekly', 'Weekly'),
        ('monthly', 'Monthly'),
    ]

    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='productivity_reports',
    )
    period = models.CharField(max_length=20, choices=PERIOD_CHOICES, default='weekly')
    start_date = models.DateField()
    end_date = models.DateField()
    report_data = models.JSONField(default=dict)

    class Meta:
        db_table = 'productivity_reports'
        verbose_name = 'Productivity Report'
        verbose_name_plural = 'Productivity Reports'
        ordering = ['-start_date']

    def __str__(self):
        return f"{self.period.capitalize()} Report ({self.start_date} - {self.end_date})"


class ActivityLog(models.Model):
    """
    Lightweight append-only activity feed log.
    """
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='activity_logs',
    )
    action = models.CharField(max_length=255)
    entity_type = models.CharField(max_length=100)
    entity_id = models.CharField(max_length=100, null=True, blank=True)
    timestamp = models.DateTimeField(auto_now_add=True, db_index=True)

    class Meta:
        db_table = 'activity_logs'
        verbose_name = 'Activity Log'
        verbose_name_plural = 'Activity Logs'
        ordering = ['-timestamp']

    def __str__(self):
        return f"{self.user.email} - {self.action} - {self.timestamp}"
