"""
Tests for authentication endpoints.
"""
from django.test import TestCase
from django.urls import reverse
from rest_framework.test import APITestCase
from rest_framework import status
from django.test import override_settings
from unittest.mock import patch
from .models import CustomUser, PasswordResetToken


class AuthenticationTests(APITestCase):

    def setUp(self):
        self.register_url = '/api/v1/auth/register/'
        self.login_url = '/api/v1/auth/login/'
        self.logout_url = '/api/v1/auth/logout/'
        self.change_password_url = '/api/v1/auth/password/change/'
        self.delete_url = '/api/v1/auth/delete/'

        self.user_data = {
            'name': 'Test User',
            'email': 'test@example.com',
            'password': 'SecurePass123!',
            'password_confirm': 'SecurePass123!',
        }

    def test_register_success(self):
        response = self.client.post(self.register_url, self.user_data, format='json')
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertTrue(response.data['success'])
        self.assertIn('tokens', response.data['data'])
        self.assertIn('access', response.data['data']['tokens'])

    def test_register_duplicate_email(self):
        self.client.post(self.register_url, self.user_data, format='json')
        response = self.client.post(self.register_url, self.user_data, format='json')
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertFalse(response.data['success'])

    def test_register_password_mismatch(self):
        data = {**self.user_data, 'password_confirm': 'WrongPassword123!'}
        response = self.client.post(self.register_url, data, format='json')
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    def test_login_success(self):
        CustomUser.objects.create_user(
            email='test@example.com',
            password='SecurePass123!',
            name='Test User',
        )
        response = self.client.post(
            self.login_url,
            {'email': 'test@example.com', 'password': 'SecurePass123!'},
            format='json',
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertTrue(response.data['success'])
        self.assertIn('tokens', response.data['data'])

    def test_login_invalid_credentials(self):
        response = self.client.post(
            self.login_url,
            {'email': 'nobody@example.com', 'password': 'WrongPass123!'},
            format='json',
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertFalse(response.data['success'])

    @override_settings(GOOGLE_OAUTH_CLIENT_ID='test-web-client-id')
    @patch('accounts.views.id_token.verify_oauth2_token')
    def test_google_login_creates_verified_account(self, verify_token):
        verify_token.return_value = {
            'email': 'google@example.com', 'email_verified': True,
            'name': 'Google User', 'sub': 'google-subject',
        }
        response = self.client.post(
            '/api/v1/auth/google/', {'id_token': 'valid-token'}, format='json'
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertTrue(response.data['success'])
        user = CustomUser.objects.get(email='google@example.com')
        self.assertTrue(user.is_verified)
        self.assertFalse(user.has_usable_password())
        self.assertIn('access', response.data['data']['tokens'])
        verify_token.assert_called_once()
        self.assertEqual(verify_token.call_args.kwargs['audience'], 'test-web-client-id')

    @override_settings(GOOGLE_OAUTH_CLIENT_ID='test-web-client-id')
    @patch('accounts.views.id_token.verify_oauth2_token')
    def test_google_login_uses_existing_email_account(self, verify_token):
        user = CustomUser.objects.create_user(
            email='existing@example.com', password='SecurePass123!', name='Existing User'
        )
        verify_token.return_value = {
            'email': 'EXISTING@example.com', 'email_verified': True,
            'name': 'Google Display Name', 'sub': 'google-subject',
        }
        response = self.client.post(
            '/api/v1/auth/google/', {'id_token': 'valid-token'}, format='json'
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(CustomUser.objects.filter(email__iexact='existing@example.com').count(), 1)
        self.assertEqual(response.data['data']['user']['id'], str(user.id))

    @override_settings(GOOGLE_OAUTH_CLIENT_ID='test-web-client-id')
    @patch('accounts.views.id_token.verify_oauth2_token')
    def test_google_login_rejects_unverified_email(self, verify_token):
        verify_token.return_value = {
            'email': 'unverified@example.com', 'email_verified': False,
        }
        response = self.client.post(
            '/api/v1/auth/google/', {'id_token': 'valid-token'}, format='json'
        )
        self.assertEqual(response.status_code, status.HTTP_401_UNAUTHORIZED)
        self.assertFalse(CustomUser.objects.filter(email='unverified@example.com').exists())

    def test_password_reset_token_can_change_password(self):
        user = CustomUser.objects.create_user(
            email='reset@example.com', password='SecurePass123!', name='Reset User'
        )
        response = self.client.post(
            '/api/v1/auth/password/reset/',
            {'email': user.email},
            format='json',
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        reset_token = PasswordResetToken.objects.get(user=user, is_used=False)
        confirm_response = self.client.post(
            '/api/v1/auth/password/reset/confirm/',
            {
                'token': reset_token.token,
                'new_password': 'NewSecurePass456!',
                'new_password_confirm': 'NewSecurePass456!',
            },
            format='json',
        )
        self.assertEqual(confirm_response.status_code, status.HTTP_200_OK)
        user.refresh_from_db()
        self.assertTrue(user.check_password('NewSecurePass456!'))
    def _get_tokens(self):
        self.client.post(self.register_url, self.user_data, format='json')
        response = self.client.post(
            self.login_url,
            {'email': self.user_data['email'], 'password': self.user_data['password']},
            format='json',
        )
        return response.data['data']['tokens']

    def test_logout(self):
        tokens = self._get_tokens()
        self.client.credentials(HTTP_AUTHORIZATION=f"Bearer {tokens['access']}")
        response = self.client.post(
            self.logout_url,
            {'refresh': tokens['refresh']},
            format='json',
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)

    def test_change_password(self):
        tokens = self._get_tokens()
        self.client.credentials(HTTP_AUTHORIZATION=f"Bearer {tokens['access']}")
        response = self.client.post(
            self.change_password_url,
            {
                'old_password': self.user_data['password'],
                'new_password': 'NewSecurePass456!',
                'new_password_confirm': 'NewSecurePass456!',
            },
            format='json',
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)

    def test_delete_account(self):
        tokens = self._get_tokens()
        self.client.credentials(HTTP_AUTHORIZATION=f"Bearer {tokens['access']}")
        response = self.client.delete(self.delete_url)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertFalse(CustomUser.objects.filter(email=self.user_data['email']).exists())
