from django.test import SimpleTestCase


class HealthCheckTests(SimpleTestCase):
    def test_render_health_check_returns_ok_without_database_access(self):
        response = self.client.get('/health-check')

        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json(), {'status': 'ok'})

