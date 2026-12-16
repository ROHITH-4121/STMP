"""
Views for Notifications and FCM tokens.
"""
from rest_framework import status
from rest_framework.views import APIView
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from drf_spectacular.utils import extend_schema

from common.exceptions import APISuccess
from .models import Notification, FCMToken
from .serializers import NotificationSerializer, FCMTokenSerializer


# ─────────────────────────────────────────────────────────────────────────────
# Notifications View  →  GET/POST /api/v1/notifications/
# ─────────────────────────────────────────────────────────────────────────────
class NotificationListView(APIView):
    permission_classes = [IsAuthenticated]

    @extend_schema(tags=['notifications'], summary='Get notifications list')
    def get(self, request):
        notifications = Notification.objects.filter(user=request.user)
        serializer = NotificationSerializer(notifications, many=True)
        return APISuccess.response(data=serializer.data)

    @extend_schema(tags=['notifications'], request=NotificationSerializer, summary='Create a notification log')
    def post(self, request):
        serializer = NotificationSerializer(data=request.data, context={'request': request})
        serializer.is_valid(raise_exception=True)
        # Link notification to the authenticated user
        serializer.save(user=request.user)
        return APISuccess.created(data=serializer.data)


# ─────────────────────────────────────────────────────────────────────────────
# FCM Token registration  →  POST /api/v1/notifications/fcm-token/
# ─────────────────────────────────────────────────────────────────────────────
class FCMTokenView(APIView):
    permission_classes = [IsAuthenticated]

    @extend_schema(tags=['notifications'], request=FCMTokenSerializer, summary='Register FCM token')
    def post(self, request):
        serializer = FCMTokenSerializer(data=request.data, context={'request': request})
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return APISuccess.response(message='FCM Token registered successfully.')
