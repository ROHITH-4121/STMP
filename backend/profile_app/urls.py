"""
URLs for profile endpoints — /api/v1/profile/
"""
from django.urls import path
from .views import ProfileView, ProfilePictureView, PreferencesView

app_name = 'profile_app'

urlpatterns = [
    # GET/PUT/PATCH /api/v1/profile/
    path('', ProfileView.as_view(), name='profile'),
    # POST/DELETE /api/v1/profile/picture/
    path('picture/', ProfilePictureView.as_view(), name='profile-picture'),
    # GET/PUT/PATCH /api/v1/profile/preferences/
    path('preferences/', PreferencesView.as_view(), name='preferences'),
]
