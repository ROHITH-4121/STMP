"""
Unit tests for notifications.
"""
from rest_framework.test import APITestCase
from rest_framework import status
from django.utils import timezone
from accounts.models import CustomUser
from .models import Notification, FCMToken


class NotificationTests(APITestCase):

    def setUp(self):
        self.user = CustomUser.objects.create_user(
            email='testnotifications@example.com',
            password='SecurePass123!',
            name='Notification User'
        )
        self.client.force_authenticate(user=self.user)

        self.list_url = '/api/v1/notifications/'
        self.token_url = '/api/v1/notifications/fcm-token/'

    def test_create_and_list_notifications(self):
        # Create a notification via API
        data = {
            'title': 'System Notification',
            'body': 'Your schedule is ready.',
            'type': 'instant'
        }
        create_response = self.client.post(self.list_url, data, format='json')
        self.assertEqual(create_response.status_code, status.HTTP_201_CREATED)
        self.assertEqual(create_response.data['data']['title'], 'System Notification')

        # List notifications
        list_response = self.client.get(self.list_url)
        self.assertEqual(list_response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(list_response.data['data']), 1)

    def test_register_fcm_token(self):
        data = {
            'token': 'fcm-dummy-token-12345',
            'deviceId': 'emulator-device-id',
            'platform': 'android'
        }
        response = self.client.post(self.token_url, data, format='json')
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertTrue(FCMToken.objects.filter(user=self.user, token='fcm-dummy-token-12345').exists())
