"""
App config for profile_app.
"""
from django.apps import AppConfig


class ProfileAppConfig(AppConfig):
    default_auto_field = 'django.db.models.BigAutoField'
    name = 'profile_app'
    verbose_name = 'User Profiles & Preferences'
