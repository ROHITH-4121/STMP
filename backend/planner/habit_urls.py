"""
URLs for habit tracking.
"""
from django.urls import path, include
from rest_framework.routers import DefaultRouter
from .views import HabitViewSet

router = DefaultRouter()
router.register('', HabitViewSet, basename='habit')

urlpatterns = [
    # GET /api/v1/habits/
    # POST /api/v1/habits/
    # GET/PUT/PATCH/DELETE /api/v1/habits/<id>/
    path('', include(router.urls)),
]
