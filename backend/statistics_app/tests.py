"""
Unit tests for productivity statistics and reporting.
"""
from rest_framework.test import APITestCase
from rest_framework import status
from django.utils import timezone
from accounts.models import CustomUser
from .models import DailyStatistics


class StatisticsTests(APITestCase):

    def setUp(self):
        self.user = CustomUser.objects.create_user(
            email='teststats@example.com',
            password='SecurePass123!',
            name='Stats User'
        )
        self.client.force_authenticate(user=self.user)

        self.today_url = '/api/v1/statistics/today/'
        self.weekly_url = '/api/v1/statistics/weekly/'
        self.dashboard_url = '/api/v1/statistics/'

    def test_get_today_statistics(self):
        response = self.client.get(self.today_url)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertIn('productivityScore', response.data['data'])

    def test_get_weekly_statistics(self):
        response = self.client.get(self.weekly_url)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        # Should return list of 7 days
        self.assertEqual(len(response.data['data']), 7)

    def test_get_dashboard_statistics(self):
        response = self.client.get(self.dashboard_url)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertIn('today', response.data['data'])
        self.assertIn('allTimeCompleted', response.data['data'])
