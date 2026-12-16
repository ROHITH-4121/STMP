"""
Database models for Categories, Tasks, and Reminders.
"""
import uuid
from django.db import models
from django.conf import settings
from common.models import TimeStampedModel


class Category(TimeStampedModel):
    """
    Category model for task organization.
    Maps to CategoryModel in Flutter.
    """
    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='categories',
        null=True,
        blank=True,
        help_text="If null, this is a system-wide default category"
    )
    name = models.CharField(max_length=100)
    icon_name = models.CharField(max_length=100, default='folder')
    color_hex = models.CharField(max_length=10, default='#2196F3')
    is_default = models.BooleanField(default=False)

    class Meta:
        db_table = 'categories'
        verbose_name = 'Category'
        verbose_name_plural = 'Categories'
        ordering = ['name']
        unique_together = ('user', 'name')

    def __str__(self):
        return self.name


class Task(TimeStampedModel):
    """
    Task model representing a smart task.
    Maps to Task model in Flutter.
    """
    PRIORITY_CHOICES = [
        ('High', 'High'),
        ('Medium', 'Medium'),
        ('Low', 'Low'),
    ]

    REMINDER_TYPE_CHOICES = [
        ('one-time', 'One-time'),
        ('daily', 'Daily'),
        ('weekly', 'Weekly'),
        ('monthly', 'Monthly'),
        ('custom', 'Custom'),
        ('birthday', 'Birthday'),
        ('anniversary', 'Anniversary'),
        ('none', 'None'),
    ]

    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='tasks',
    )
    title = models.CharField(max_length=255)
    description = models.TextField(blank=True, default='')
    due_date = models.DateTimeField(db_index=True)
    priority = models.CharField(max_length=10, choices=PRIORITY_CHOICES, default='Medium')
    category_relation = models.ForeignKey(
        Category,
        on_delete=models.SET_NULL,
        related_name='tasks',
        null=True,
        blank=True,
    )
    category = models.CharField(max_length=100, default='General')  # String field to match Flutter's simple model field
    is_completed = models.BooleanField(default=False, db_index=True)
    notes = models.TextField(blank=True, default='')
    reminder_type = models.CharField(max_length=20, choices=REMINDER_TYPE_CHOICES, default='none')
    has_reminder = models.BooleanField(default=False)

    class Meta:
        db_table = 'tasks'
        verbose_name = 'Task'
        verbose_name_plural = 'Tasks'
        ordering = ['due_date', '-priority']

    def __str__(self):
        return f"{self.title} ({self.priority})"


class Reminder(TimeStampedModel):
    """
    Reminder model for task alerts.
    Maps to ReminderModel in Flutter.
    """
    task = models.ForeignKey(
        Task,
        on_delete=models.CASCADE,
        related_name='reminders',
    )
    scheduled_time = models.DateTimeField()
    reminder_type = models.CharField(max_length=20, default='one-time')
    is_enabled = models.BooleanField(default=True)
    voice_enabled = models.BooleanField(default=True)

    class Meta:
        db_table = 'reminders'
        verbose_name = 'Reminder'
        verbose_name_plural = 'Reminders'
        ordering = ['scheduled_time']

    def __str__(self):
        return f"Reminder for {self.task.title} at {self.scheduled_time}"
