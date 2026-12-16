"""
ASGI config for Smart Task Manager Pro backend.
"""
import os
from django.core.asgi import get_asgi_application

os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'backend.settings.development')
application = get_asgi_application()
