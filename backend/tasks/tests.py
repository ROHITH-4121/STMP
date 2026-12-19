"""
Unit tests for tasks, categories and bulk endpoints.
"""
from rest_framework.test import APITestCase
from rest_framework import status
from django.utils import timezone
from datetime import timedelta
from accounts.models import CustomUser
from .models import Category, Task


class TaskTests(APITestCase):

    def setUp(self):
        self.user = CustomUser.objects.create_user(
            email='testtasks@example.com',
            password='SecurePass123!',
            name='Tasks User'
        )
        self.client.force_authenticate(user=self.user)

        # Create some categories
        self.cat1 = Category.objects.create(name='Work', user=self.user)
        self.cat_default = Category.objects.create(name='General', is_default=True)

        self.tasks_url = '/api/v1/tasks/'
        self.bulk_tasks_url = '/api/v1/tasks/bulk/'
        self.categories_url = '/api/v1/categories/'

        # Mock Task Data
        self.task_data = {
            'title': 'Test Task',
            'description': 'A task description',
            'dueDate': (timezone.now() + timedelta(days=1)).isoformat(),
            'priority': 'High',
            'category': 'Work',
            'notes': 'Some notes',
            'reminderType': 'one-time',
            'hasReminder': True
        }

    def test_create_task(self):
        response = self.client.post(self.tasks_url, self.task_data, format='json')
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertEqual(response.data['data']['title'], 'Test Task')
        self.assertEqual(response.data['data']['category'], 'Work')
        self.assertTrue(response.data['data']['hasReminder'])

    def test_list_tasks(self):
        Task.objects.create(
            user=self.user,
            title='Task A',
            due_date=timezone.now() + timedelta(hours=1),
            priority='Medium'
        )
        response = self.client.get(self.tasks_url)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(response.data['data']), 1)

    def test_bulk_sync(self):
        import uuid
        task_id_1 = str(uuid.uuid4())
        task_id_2 = str(uuid.uuid4())
        bulk_data = {
            'tasks': [
                {
                    'id': task_id_1,
                    'title': 'Bulk Task 1',
                    'dueDate': (timezone.now() + timedelta(days=1)).isoformat(),
                    'priority': 'Low',
                    'category': 'Work'
                },
                {
                    'id': task_id_2,
                    'title': 'Bulk Task 2',
                    'dueDate': (timezone.now() + timedelta(days=2)).isoformat(),
                    'priority': 'Medium',
                    'category': 'General'
                }
            ]
        }
        response = self.client.post(self.bulk_tasks_url, bulk_data, format='json')
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(Task.objects.filter(user=self.user).count(), 2)
        returned_ids = {task['id'] for task in response.data['data']}
        self.assertSetEqual(returned_ids, {task_id_1, task_id_2})

        # Re-uploading a local snapshot must update those UUIDs in place rather
        # than creating new server IDs for the same tasks.
        repeated_response = self.client.post(
            self.bulk_tasks_url, bulk_data, format='json'
        )
        self.assertEqual(repeated_response.status_code, status.HTTP_200_OK)
        self.assertEqual(Task.objects.filter(user=self.user).count(), 2)

    def test_create_category(self):
        response = self.client.post(self.categories_url, {'name': 'Personal', 'iconName': 'person', 'colorHex': '#FF5722'}, format='json')
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertTrue(Category.objects.filter(user=self.user, name='Personal').exists())
