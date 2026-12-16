"""
URLs for settings endpoints — /api/v1/settings/
"""
from django.urls import path
from .views import AppSettingsView

app_name = 'settings'

urlpatterns = [
    # GET/PUT/PATCH /api/v1/settings/
    path('', AppSettingsView.as_view(), name='app-settings'),
]
