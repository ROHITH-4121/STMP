"""
URLs for tasks app.
"""
from django.urls import path, include
from rest_framework.routers import DefaultRouter
from .views import TaskViewSet, TaskBulkView

router = DefaultRouter()
router.register('', TaskViewSet, basename='task')

urlpatterns = [
    # POST/DELETE /api/v1/tasks/bulk/
    path('bulk/', TaskBulkView.as_view(), name='task-bulk'),
    # Default ViewSet endpoints:
    # GET /api/v1/tasks/
    # POST /api/v1/tasks/
    # GET /api/v1/tasks/<id>/
    # PUT/PATCH /api/v1/tasks/<id>/
    # DELETE /api/v1/tasks/<id>/
    path('', include(router.urls)),
]
