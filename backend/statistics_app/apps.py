"""
App config for statistics_app app.
"""
from django.apps import AppConfig


class StatisticsAppConfig(AppConfig):
    default_auto_field = 'django.db.models.BigAutoField'
    name = 'statistics_app'
    verbose_name = 'Productivity Statistics & Activity Logs'
