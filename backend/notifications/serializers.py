"""
Serializers for notifications.
"""
from rest_framework import serializers
from .models import Notification, FCMToken


class NotificationSerializer(serializers.ModelSerializer):
    scheduledAt = serializers.DateTimeField(source='scheduled_at', required=False, allow_null=True)
    type = serializers.CharField(source='notif_type', required=False, default='instant')
    taskId = serializers.CharField(source='task_id_str', required=False, allow_null=True)
    isDelivered = serializers.BooleanField(source='is_delivered', required=False, default=False)
    createdAt = serializers.DateTimeField(source='created_at', read_only=True)

    class Meta:
        model = Notification
        fields = ['id', 'title', 'body', 'scheduledAt', 'type', 'taskId', 'isDelivered', 'createdAt']


class FCMTokenSerializer(serializers.ModelSerializer):
    deviceId = serializers.CharField(source='device_id', required=False, allow_blank=True, allow_null=True)

    class Meta:
        model = FCMToken
        fields = ['token', 'deviceId', 'platform']

    def create(self, validated_data):
        request = self.context.get('request')
        if request and request.user.is_authenticated:
            validated_data['user'] = request.user
            # Update or create to avoid token duplicates for same device
            token = validated_data.get('token')
            fcm_token_obj, created = FCMToken.objects.update_or_create(
                user=request.user,
                token=token,
                defaults={
                    'device_id': validated_data.get('device_id'),
                    'platform': validated_data.get('platform')
                }
            )
            return fcm_token_obj
        return super().create(validated_data)
