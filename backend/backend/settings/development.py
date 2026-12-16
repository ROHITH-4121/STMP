"""
Django development settings for Smart Task Manager Pro.
"""
from .base import *
import os
DEBUG = os.environ.get('DEBUG', 'True').lower() in ('true', '1', 'yes')
# Development - allow all for simplicity
CORS_ALLOW_ALL_ORIGINS = True

# Django Debug Toolbar (optional, can install separately)
INTERNAL_IPS = ['127.0.0.1']

# Email backend is read from the backend .env through base.py.
# It defaults to the console backend when EMAIL_BACKEND is not configured.

# Logging
LOGGING = {
    'version': 1,
    'disable_existing_loggers': False,
    'formatters': {
        'verbose': {
            'format': '{levelname} {asctime} {module} {process:d} {thread:d} {message}',
            'style': '{',
        },
    },
    'handlers': {
        'console': {
            'class': 'logging.StreamHandler',
            'formatter': 'verbose',
        },
    },
    'root': {
        'handlers': ['console'],
        'level': 'DEBUG',
    },
    'loggers': {
        'django': {
            'handlers': ['console'],
            'level': 'INFO',
            'propagate': False,
        },
        'django.db.backends': {
            'handlers': ['console'],
            'level': 'WARNING',
            'propagate': False,
        },
    },
}
