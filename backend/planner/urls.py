"""
URLs for planner app.
"""
from django.urls import path, include
from rest_framework.routers import DefaultRouter
from .views import (
    PlannerSettingsView,
    GenerateScheduleView,
    RegenerateScheduleView,
    PlannerInsightsView,
    ScheduleEntryViewSet,
)

router = DefaultRouter()
router.register('schedule', ScheduleEntryViewSet, basename='schedule-entry')

urlpatterns = [
    # GET/PUT/PATCH /api/v1/planner/settings/
    path('settings/', PlannerSettingsView.as_view(), name='planner-settings'),

    # POST /api/v1/planner/generate/
    path('generate/', GenerateScheduleView.as_view(), name='generate-schedule'),

    # POST /api/v1/planner/regenerate/
    path('regenerate/', RegenerateScheduleView.as_view(), name='regenerate-schedule'),

    # GET/PATCH /api/v1/planner/insights/
    path('insights/', PlannerInsightsView.as_view(), name='planner-insights'),

    # ViewSet endpoints:
    # GET /api/v1/planner/schedule/
    # POST /api/v1/planner/schedule/
    # GET/PUT/PATCH/DELETE /api/v1/planner/schedule/<id>/
    path('', include(router.urls)),
]
