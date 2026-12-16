"""
Profile, settings, and theme models.
Maps to Flutter's UserModel, AppSettingsModel, and ThemePreference.
"""
import uuid
from django.db import models
from django.conf import settings


def user_avatar_path(instance, filename):
    ext = filename.rsplit('.', 1)[-1]
    return f"avatars/{instance.user.id}/{uuid.uuid4()}.{ext}"


class UserProfile(models.Model):
    """Extended user profile — maps to Flutter's UserModel."""

    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    user = models.OneToOneField(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='profile',
    )
    avatar = models.ImageField(
        upload_to=user_avatar_path,
        null=True,
        blank=True,
    )
    bio = models.TextField(max_length=500, blank=True, default='')
    timezone = models.CharField(max_length=64, default='Asia/Kolkata')
    language = models.CharField(max_length=10, default='en')
    time_format = models.CharField(
        max_length=2,
        choices=[('12', '12-hour'), ('24', '24-hour')],
        default='12',
    )
    date_format = models.CharField(max_length=20, default='MM/dd/yyyy')
    week_starts_on = models.CharField(
        max_length=10,
        choices=[
            ('Monday', 'Monday'),
            ('Sunday', 'Sunday'),
            ('Saturday', 'Saturday'),
        ],
        default='Monday',
    )
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = 'user_profiles'
        verbose_name = 'User Profile'

    def __str__(self):
        return f"Profile({self.user.email})"

    @property
    def avatar_url(self):
        if self.avatar:
            return self.avatar.url
        return None


class ThemePreference(models.Model):
    """Theme settings — maps to Flutter's ThemePreference."""

    THEME_MODE_CHOICES = [
        ('light', 'Light'),
        ('dark', 'Dark'),
        ('system', 'System'),
    ]

    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    user = models.OneToOneField(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='theme_preference',
    )
    mode = models.CharField(max_length=10, choices=THEME_MODE_CHOICES, default='system')
    accent_color = models.CharField(max_length=7, default='#6C63FF')  # hex
    font_size = models.CharField(
        max_length=10,
        choices=[('small', 'Small'), ('medium', 'Medium'), ('large', 'Large')],
        default='medium',
    )
    use_material_you = models.BooleanField(default=False)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = 'theme_preferences'
        verbose_name = 'Theme Preference'

    def __str__(self):
        return f"Theme({self.user.email}, {self.mode})"


class AppSettings(models.Model):
    """Application settings — maps to Flutter's AppSettingsModel."""

    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    user = models.OneToOneField(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='app_settings',
    )

    # Notifications
    notifications_enabled = models.BooleanField(default=True)
    sound_enabled = models.BooleanField(default=True)
    vibration_enabled = models.BooleanField(default=True)
    reminder_notifications = models.BooleanField(default=True)
    planner_notifications = models.BooleanField(default=True)

    # AI & Planner
    ai_suggestions_enabled = models.BooleanField(default=True)
    auto_schedule_enabled = models.BooleanField(default=False)

    # Data & Privacy
    analytics_enabled = models.BooleanField(default=True)
    crash_reports_enabled = models.BooleanField(default=True)
    cloud_sync_enabled = models.BooleanField(default=False)

    # Display
    show_completed_tasks = models.BooleanField(default=True)
    default_task_view = models.CharField(
        max_length=10,
        choices=[('list', 'List'), ('board', 'Board'), ('calendar', 'Calendar')],
        default='list',
    )

    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = 'app_settings'
        verbose_name = 'App Settings'
        verbose_name_plural = 'App Settings'

    def __str__(self):
        return f"Settings({self.user.email})"
