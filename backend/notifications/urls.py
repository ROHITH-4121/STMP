"""
URLs for notifications app.
"""
from django.urls import path
from .views import NotificationListView, FCMTokenView

app_name = 'notifications'

urlpatterns = [
    # GET/POST /api/v1/notifications/
    path('', NotificationListView.as_view(), name='notification-list'),
    # POST /api/v1/notifications/fcm-token/
    path('fcm-token/', FCMTokenView.as_view(), name='fcm-token'),
]
