"""
Database models for AI Planner (ScheduleEntry, Habit, PlannerSettings, PlannerInsight).
Extended with full lifestyle fields to support the complete AI productivity coach.
"""
import uuid
from django.db import models
from django.conf import settings
from common.models import TimeStampedModel


class PlannerSettings(TimeStampedModel):
    """
    Extended planner settings for AI lifestyle-aware schedule generation.
    Maps to PlannerSettingsModel in Flutter.
    """
    USER_TYPE_CHOICES = [
        ('student', 'Student'),
        ('professional', 'Working Professional'),
        ('freelancer', 'Freelancer'),
        ('other', 'Other'),
    ]

    WORK_MODE_CHOICES = [
        ('Office', 'Office'),
        ('Home', 'Home (WFH)'),
        ('Hybrid', 'Hybrid'),
        ('College', 'College'),
    ]

    PEAK_CHOICES = [
        ('Morning', 'Morning'),
        ('Afternoon', 'Afternoon'),
        ('Evening', 'Evening'),
        ('Night', 'Night'),
    ]

    user = models.OneToOneField(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='planner_settings',
    )

    # ── Personal Info ──────────────────────────────────────────────────────
    occupation = models.CharField(max_length=100, default='', blank=True)
    user_type = models.CharField(max_length=50, choices=USER_TYPE_CHOICES, default='professional')
    timezone_str = models.CharField(max_length=50, default='UTC')

    # ── Daily Times ───────────────────────────────────────────────────────
    wake_time = models.TimeField(default='06:00:00')
    sleep_time = models.TimeField(default='22:30:00')
    leave_time = models.TimeField(default='08:30:00')
    return_time = models.TimeField(default='17:30:00')

    # ── Work Settings ─────────────────────────────────────────────────────
    work_mode = models.CharField(max_length=50, choices=WORK_MODE_CHOICES, default='Office')
    work_on_weekends = models.BooleanField(default=False)
    # JSON list of weekday numbers: 1=Mon ... 7=Sun
    working_days = models.JSONField(default=list)
    commute_minutes = models.IntegerField(default=30)

    # ── Meal Durations ───────────────────────────────────────────────────
    breakfast_minutes = models.IntegerField(default=30)
    lunch_minutes = models.IntegerField(default=45)
    dinner_minutes = models.IntegerField(default=45)

    # ── Morning Prep ──────────────────────────────────────────────────────
    bath_minutes = models.IntegerField(default=20)
    ready_minutes = models.IntegerField(default=15)

    # ── Lifestyle Durations ───────────────────────────────────────────────
    exercise_minutes = models.IntegerField(default=45)
    meditation_minutes = models.IntegerField(default=15)
    reading_minutes = models.IntegerField(default=30)
    family_time_minutes = models.IntegerField(default=60)
    entertainment_minutes = models.IntegerField(default=60)

    # ── Coaching Reminders ────────────────────────────────────────────────
    remind_water = models.BooleanField(default=True)
    remind_stretching = models.BooleanField(default=True)
    remind_exercise = models.BooleanField(default=True)
    remind_medication = models.BooleanField(default=False)
    remind_sleep = models.BooleanField(default=True)

    # ── Productivity Blueprint ────────────────────────────────────────────
    peak_productivity = models.CharField(max_length=50, choices=PEAK_CHOICES, default='Morning')
    focus_duration = models.IntegerField(default=45, help_text='Focus session duration in minutes')
    short_break_duration = models.IntegerField(default=5, help_text='Short break in minutes')
    long_break_duration = models.IntegerField(default=15, help_text='Long break in minutes')
    break_duration = models.IntegerField(default=10, help_text='General preferred break duration')

    # ── Goals ─────────────────────────────────────────────────────────────
    goals = models.JSONField(default=list)

    # ── Pomodoro / Legacy ─────────────────────────────────────────────────
    work_start_time = models.TimeField(default='09:00:00')
    work_end_time = models.TimeField(default='17:00:00')
    daily_goals = models.IntegerField(default=3)
    weekly_goals = models.IntegerField(default=15)

    class Meta:
        db_table = 'planner_settings'
        verbose_name = 'Planner Settings'
        verbose_name_plural = 'Planner Settings'

    def __str__(self):
        return f"PlannerSettings({self.user.email})"

    def get_working_days(self):
        """Return working_days as list, defaulting to Mon–Fri."""
        days = self.working_days
        if not days:
            return [1, 2, 3, 4, 5]
        return days


class ScheduleEntry(TimeStampedModel):
    """
    A single entry in the daily planner.
    Maps to ScheduleEntryModel in Flutter.
    """
    CATEGORY_CHOICES = [
        ('Routine', 'Routine'),
        ('Health', 'Health'),
        ('Work', 'Work'),
        ('Study', 'Study'),
        ('Personal', 'Personal'),
        ('Fitness', 'Fitness'),
        ('Shopping', 'Shopping'),
        ('Home', 'Home'),
        ('General', 'General'),
    ]

    TYPE_CHOICES = [
        ('sleep', 'Sleep'),
        ('meal', 'Meal'),
        ('commute', 'Commute'),
        ('work_session', 'Work Session'),
        ('task', 'Task'),
        ('break', 'Break'),
        ('reminder', 'Reminder'),
        ('wake_up', 'Wake up'),
    ]

    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='schedule_entries',
    )
    title = models.CharField(max_length=255)
    start_time = models.DateTimeField(db_index=True)
    end_time = models.DateTimeField()
    category = models.CharField(max_length=50, choices=CATEGORY_CHOICES, default='General')
    entry_type = models.CharField(max_length=30, choices=TYPE_CHOICES, default='task')
    is_completed = models.BooleanField(default=False, db_index=True)
    task_relation = models.ForeignKey(
        'tasks.Task',
        on_delete=models.SET_NULL,
        related_name='schedule_entries',
        null=True,
        blank=True
    )
    task_id_str = models.CharField(max_length=100, null=True, blank=True)
    priority = models.CharField(max_length=20, default='Medium')
    difficulty = models.CharField(max_length=20, default='Medium')

    class Meta:
        db_table = 'schedule_entries'
        verbose_name = 'Schedule Entry'
        verbose_name_plural = 'Schedule Entries'
        ordering = ['start_time']

    def __str__(self):
        return f"{self.title} ({self.start_time} - {self.end_time})"


class Habit(TimeStampedModel):
    """
    Habit tracking model.
    Maps to HabitModel in Flutter.
    """
    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='habits',
    )
    title = models.CharField(max_length=255)
    category = models.CharField(max_length=100, default='Health')
    target_minutes = models.IntegerField(default=30)
    completed_streak_days = models.IntegerField(default=0)
    is_completed_today = models.BooleanField(default=False)

    class Meta:
        db_table = 'habits'
        verbose_name = 'Habit'
        verbose_name_plural = 'Habits'
        ordering = ['-created_at']

    def __str__(self):
        return self.title


class PlannerInsight(TimeStampedModel):
    """
    AI-generated daily coaching insights per user per day.
    """
    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='planner_insights',
    )
    date = models.DateField(db_index=True)
    # JSON list of insight strings
    insights = models.JSONField(default=list)
    productivity_score = models.IntegerField(default=0)
    tasks_completed = models.IntegerField(default=0)
    tasks_scheduled = models.IntegerField(default=0)

    class Meta:
        db_table = 'planner_insights'
        verbose_name = 'Planner Insight'
        verbose_name_plural = 'Planner Insights'
        unique_together = ('user', 'date')
        ordering = ['-date']

    def __str__(self):
        return f"Insights({self.user.email}, {self.date})"
