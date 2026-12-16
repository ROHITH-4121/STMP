"""
Tests for profile, theme preference and app settings.
"""
from rest_framework.test import APITestCase
from rest_framework import status
from accounts.models import CustomUser
from .models import UserProfile, ThemePreference, AppSettings


class ProfileTests(APITestCase):

    def setUp(self):
        self.user = CustomUser.objects.create_user(
            email='testprofile@example.com',
            password='SecurePass123!',
            name='Profile User'
        )
        self.profile = UserProfile.objects.create(user=self.user)
        self.theme = ThemePreference.objects.create(user=self.user)
        self.settings = AppSettings.objects.create(user=self.user)

        # URLs
        self.profile_url = '/api/v1/profile/'
        self.preferences_url = '/api/v1/profile/preferences/'
        self.settings_url = '/api/v1/settings/'

    def test_get_profile(self):
        self.client.force_authenticate(user=self.user)
        response = self.client.get(self.profile_url)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data['data']['name'], 'Profile User')

    def test_update_profile(self):
        self.client.force_authenticate(user=self.user)
        response = self.client.patch(
            self.profile_url,
            {'name': 'Updated Name', 'bio': 'New Bio'},
            format='json'
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data['data']['name'], 'Updated Name')
        self.assertEqual(response.data['data']['bio'], 'New Bio')

    def test_get_preferences(self):
        self.client.force_authenticate(user=self.user)
        response = self.client.get(self.preferences_url)
        self.assertEqual(response.status_code, status.HTTP_200_OK)

    def test_update_preferences(self):
        self.client.force_authenticate(user=self.user)
        response = self.client.patch(
            self.preferences_url,
            {'mode': 'dark', 'accent_color': '#FFFFFF'},
            format='json'
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data['data']['mode'], 'dark')
        self.assertEqual(response.data['data']['accent_color'], '#FFFFFF')

    def test_get_settings(self):
        self.client.force_authenticate(user=self.user)
        response = self.client.get(self.settings_url)
        self.assertEqual(response.status_code, status.HTTP_200_OK)

    def test_update_settings(self):
        self.client.force_authenticate(user=self.user)
        response = self.client.patch(
            self.settings_url,
            {'notifications_enabled': False, 'auto_schedule_enabled': True},
            format='json'
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertFalse(response.data['data']['notifications_enabled'])
        self.assertTrue(response.data['data']['auto_schedule_enabled'])
