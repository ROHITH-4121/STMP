"""
Serializers for productivity statistics.
"""
from rest_framework import serializers
from .models import DailyStatistics, ProductivityReport, ActivityLog


class DailyStatisticsSerializer(serializers.ModelSerializer):
    productivityScore = serializers.IntegerField(source='productivity_score')
    tasksCompleted = serializers.IntegerField(source='tasks_completed')
    pendingTasks = serializers.IntegerField(source='pending_tasks')
    focusMinutes = serializers.IntegerField(source='focus_minutes')
    breakMinutes = serializers.IntegerField(source='break_minutes')
    healthScore = serializers.IntegerField(source='health_score')
    waterIntakeMl = serializers.IntegerField(source='water_intake_ml')
    suggestions = serializers.JSONField(source='suggestions_json', required=False)

    class Meta:
        model = DailyStatistics
        fields = [
            'productivityScore', 'tasksCompleted', 'pendingTasks',
            'focusMinutes', 'breakMinutes', 'healthScore', 'waterIntakeMl',
            'suggestions', 'date'
        ]
