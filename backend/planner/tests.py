"""
Unit tests for AI planner settings, schedule entry, generation and habits.
"""
from rest_framework.test import APITestCase
from rest_framework import status
from django.utils import timezone
from datetime import timedelta
import datetime
from accounts.models import CustomUser
from tasks.models import Task
from planner.models import PlannerSettings, Habit, ScheduleEntry


class PlannerTests(APITestCase):

    def setUp(self):
        self.user = CustomUser.objects.create_user(
            email='testplanner@example.com',
            password='SecurePass123!',
            name='Planner User'
        )
        self.client.force_authenticate(user=self.user)

        self.settings_url = '/api/v1/planner/settings/'
        self.generate_url = '/api/v1/planner/generate/'
        self.schedule_url = '/api/v1/planner/schedule/'
        self.habits_url = '/api/v1/habits/'

        # Setup standard task due today to verify generation uses it
        self.task = Task.objects.create(
            user=self.user,
            title='Important Work',
            due_date=timezone.now() + timedelta(hours=2),
            priority='High'
        )

        self.habit = Habit.objects.create(
            user=self.user,
            title='Read Books',
            category='Personal',
            target_minutes=20
        )

    def test_get_settings(self):
        response = self.client.get(self.settings_url)
        self.assertEqual(response.status_code, status.HTTP_200_OK)

    def test_update_settings(self):
        response = self.client.patch(
            self.settings_url,
            {'focusDuration': 30, 'dailyGoals': 5},
            format='json'
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data['data']['focusDuration'], 30)

    def test_generate_schedule(self):
        response = self.client.post(self.generate_url, format='json')
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertTrue(len(response.data['data']) > 0)
        # Ensure our task focus session is included in generated entries
        titles = [entry['title'] for entry in response.data['data']]
        self.assertTrue(any("Important Work" in title for title in titles))

    def test_list_habits(self):
        response = self.client.get(self.habits_url)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(response.data['data']), 1)

    def test_create_habit(self):
        response = self.client.post(
            self.habits_url,
            {'title': 'Drink Water', 'category': 'Health', 'targetMinutes': 10},
            format='json'
        )
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertEqual(response.data['data']['title'], 'Drink Water')
