"""
Views for productivity statistics and reporting.
Calculates stats dynamically based on actual tasks and activities.
"""
from django.utils import timezone
import datetime
from rest_framework import status
from rest_framework.views import APIView
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from drf_spectacular.utils import extend_schema

from common.exceptions import APISuccess
from tasks.models import Task
from .models import DailyStatistics, ProductivityReport, ActivityLog
from .serializers import DailyStatisticsSerializer


class DailyStatisticsBaseView(APIView):
    permission_classes = [IsAuthenticated]

    def _get_or_create_today_stats(self, user):
        today = timezone.localtime(timezone.now()).date()
        stats, created = DailyStatistics.objects.get_or_create(user=user, date=today)

        # Recalculate stats dynamically based on tasks
        completed_count = Task.objects.filter(user=user, is_completed=True, due_date__date=today).count()
        pending_count = Task.objects.filter(user=user, is_completed=False, due_date__date=today).count()
        total_count = completed_count + pending_count

        stats.tasks_completed = completed_count
        stats.pending_tasks = pending_count

        # Dynamic productivity score calculation (simple formula)
        if total_count > 0:
            stats.productivity_score = int((completed_count / total_count) * 100)
        else:
            stats.productivity_score = 0

        # Health score calculation based on water intake (target: 2000ml)
        water_target = 2000
        water_pct = (stats.water_intake_ml / water_target) if stats.water_intake_ml < water_target else 1.0
        stats.health_score = int(water_pct * 100)

        # Mock recommendations/suggestions
        suggestions = []
        if stats.productivity_score < 50:
            suggestions.append("Try breaking down your tasks into smaller, manageable chunks.")
        if stats.water_intake_ml < 1500:
            suggestions.append("Remember to drink more water to keep your focus sharp.")
        if total_count == 0:
            suggestions.append("Plan your day! Add a few tasks to get started.")
        else:
            suggestions.append("Keep up the great work! You've got this.")

        stats.suggestions_json = suggestions
        stats.save()
        return stats


# ─────────────────────────────────────────────────────────────────────────────
# Today's Stats  →  GET /api/v1/statistics/today/
# ─────────────────────────────────────────────────────────────────────────────
class TodayStatisticsView(DailyStatisticsBaseView):

    @extend_schema(tags=['statistics'], summary="Get today's productivity statistics")
    def get(self, request):
        stats = self._get_or_create_today_stats(request.user)
        serializer = DailyStatisticsSerializer(stats)
        return APISuccess.response(data=serializer.data)


# ─────────────────────────────────────────────────────────────────────────────
# Weekly Stats  →  GET /api/v1/statistics/weekly/
# ─────────────────────────────────────────────────────────────────────────────
class WeeklyStatisticsView(DailyStatisticsBaseView):

    @extend_schema(tags=['statistics'], summary="Get past week's productivity statistics")
    def get(self, request):
        user = request.user
        today = timezone.localtime(timezone.now()).date()
        past_week = [today - datetime.timedelta(days=i) for i in range(7)]

        # Get or create stats for each day of the past week
        weekly_stats = []
        for day in reversed(past_week):
            stats, _ = DailyStatistics.objects.get_or_create(user=user, date=day)
            
            # Simple calculations for each day
            completed_count = Task.objects.filter(user=user, is_completed=True, due_date__date=day).count()
            pending_count = Task.objects.filter(user=user, is_completed=False, due_date__date=day).count()
            total_count = completed_count + pending_count
            
            stats.tasks_completed = completed_count
            stats.pending_tasks = pending_count
            if total_count > 0:
                stats.productivity_score = int((completed_count / total_count) * 100)
            stats.save()
            weekly_stats.append(stats)

        serializer = DailyStatisticsSerializer(weekly_stats, many=True)
        return APISuccess.response(data=serializer.data)


# ─────────────────────────────────────────────────────────────────────────────
# Statistics Dashboard  →  GET /api/v1/statistics/
# ─────────────────────────────────────────────────────────────────────────────
class StatisticsDashboardView(DailyStatisticsBaseView):

    @extend_schema(tags=['statistics'], summary="Get overall statistics dashboard")
    def get(self, request):
        # Return today's stats + weekly list
        today_stats = self._get_or_create_today_stats(request.user)
        today_data = DailyStatisticsSerializer(today_stats).data
        
        # Calculate totals
        all_completed = Task.objects.filter(user=request.user, is_completed=True).count()
        all_pending = Task.objects.filter(user=request.user, is_completed=False).count()
        
        return APISuccess.response(data={
            'today': today_data,
            'allTimeCompleted': all_completed,
            'allTimePending': all_pending,
        })
