"""
URLs for statistics app.
"""
from django.urls import path
from .views import TodayStatisticsView, WeeklyStatisticsView, StatisticsDashboardView

app_name = 'statistics_app'

urlpatterns = [
    # GET /api/v1/statistics/
    path('', StatisticsDashboardView.as_view(), name='statistics-dashboard'),
    # GET /api/v1/statistics/today/
    path('today/', TodayStatisticsView.as_view(), name='statistics-today'),
    # GET /api/v1/statistics/weekly/
    path('weekly/', WeeklyStatisticsView.as_view(), name='statistics-weekly'),
]
