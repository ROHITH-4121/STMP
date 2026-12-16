"""
Views for Tasks and Categories.
"""
from rest_framework import status, viewsets
from rest_framework.views import APIView
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from django_filters.rest_framework import DjangoFilterBackend
from rest_framework.filters import SearchFilter, OrderingFilter
from drf_spectacular.utils import extend_schema

from common.exceptions import APISuccess
from common.permissions import IsOwner
from .models import Category, Task, Reminder
from .serializers import (
    CategorySerializer,
    TaskSerializer,
    ReminderSerializer,
    TaskBulkSyncSerializer,
)


# ─────────────────────────────────────────────────────────────────────────────
# Task ViewSet  →  /api/v1/tasks/
# ─────────────────────────────────────────────────────────────────────────────
class TaskViewSet(viewsets.ModelViewSet):
    permission_classes = [IsAuthenticated, IsOwner]
    serializer_class = TaskSerializer
    filter_backends = [DjangoFilterBackend, SearchFilter, OrderingFilter]
    filterset_fields = ['is_completed', 'priority', 'category', 'reminder_type', 'has_reminder']
    search_fields = ['title', 'description', 'notes']
    ordering_fields = ['due_date', 'priority', 'created_at']
    ordering = ['due_date']

    def get_queryset(self):
        return Task.objects.filter(user=self.request.user)

    def perform_create(self, serializer):
        serializer.save(user=self.request.user)

    @extend_schema(tags=['tasks'], summary='List all tasks')
    def list(self, request, *args, **kwargs):
        queryset = self.filter_queryset(self.get_queryset())
        page = self.paginate_queryset(queryset)
        if page is not None:
            serializer = self.get_serializer(page, many=True)
            return self.get_paginated_response(serializer.data)
        serializer = self.get_serializer(queryset, many=True)
        return APISuccess.response(data=serializer.data)

    @extend_schema(tags=['tasks'], summary='Create a new task')
    def create(self, request, *args, **kwargs):
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        self.perform_create(serializer)
        return APISuccess.created(data=serializer.data)

    @extend_schema(tags=['tasks'], summary='Retrieve a task details')
    def retrieve(self, request, *args, **kwargs):
        instance = self.get_object()
        serializer = self.get_serializer(instance)
        return APISuccess.response(data=serializer.data)

    @extend_schema(tags=['tasks'], summary='Update task details')
    def update(self, request, *args, **kwargs):
        partial = kwargs.pop('partial', False)
        instance = self.get_object()
        serializer = self.get_serializer(instance, data=request.data, partial=partial)
        serializer.is_valid(raise_exception=True)
        self.perform_update(serializer)
        return APISuccess.response(data=serializer.data, message='Task updated.')

    @extend_schema(tags=['tasks'], summary='Partially update task details')
    def partial_update(self, request, *args, **kwargs):
        return super().partial_update(request, *args, **kwargs)

    @extend_schema(tags=['tasks'], summary='Delete a task')
    def destroy(self, request, *args, **kwargs):
        instance = self.get_object()
        self.perform_destroy(instance)
        return APISuccess.deleted(message='Task deleted.')


# ─────────────────────────────────────────────────────────────────────────────
# Task Bulk Operation  →  POST /api/v1/tasks/bulk/
# ─────────────────────────────────────────────────────────────────────────────
class TaskBulkView(APIView):
    permission_classes = [IsAuthenticated]

    @extend_schema(
        tags=['tasks'],
        request=TaskBulkSyncSerializer,
        summary='Bulk synchronize/upload tasks',
        description='Takes an array of tasks and updates or creates them.'
    )
    def post(self, request):
        serializer = TaskBulkSyncSerializer(data=request.data, context={'request': request})
        serializer.is_valid(raise_exception=True)
        tasks = serializer.save()
        response_serializer = TaskSerializer(tasks, many=True, context={'request': request})
        return APISuccess.response(data=response_serializer.data, message='Tasks synced.')

    @extend_schema(
        tags=['tasks'],
        summary='Bulk delete all tasks or a list of tasks',
        description='Send a list of task IDs in the body to bulk delete them. Format: {"ids": ["uuid-1", "uuid-2"]}'
    )
    def delete(self, request):
        ids = request.data.get('ids', [])
        if not ids:
            # If no ids are provided, delete ALL tasks of the user
            Task.objects.filter(user=request.user).delete()
            return APISuccess.deleted(message='All tasks deleted.')
        
        deleted_count, _ = Task.objects.filter(user=request.user, id__in=ids).delete()
        return APISuccess.deleted(message=f'{deleted_count} tasks deleted.')


# ─────────────────────────────────────────────────────────────────────────────
# Category ViewSet  →  /api/v1/categories/
# ─────────────────────────────────────────────────────────────────────────────
class CategoryViewSet(viewsets.ModelViewSet):
    permission_classes = [IsAuthenticated]
    serializer_class = CategorySerializer

    def get_queryset(self):
        # Return both user-defined and global system-wide default categories
        from django.db.models import Q
        return Category.objects.filter(Q(user=self.request.user) | Q(is_default=True))

    def perform_create(self, serializer):
        serializer.save(user=self.request.user)

    @extend_schema(tags=['categories'], summary='List all categories')
    def list(self, request, *args, **kwargs):
        queryset = self.get_queryset()
        serializer = self.get_serializer(queryset, many=True)
        return APISuccess.response(data=serializer.data)

    @extend_schema(tags=['categories'], summary='Create a new category')
    def create(self, request, *args, **kwargs):
        # Prevent duplicates
        name = request.data.get('name')
        if Category.objects.filter(user=request.user, name=name).exists():
            return Response(
                {'success': False, 'error': {'code': 'conflict', 'message': 'Category already exists'}},
                status=status.HTTP_409_CONFLICT
            )
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        self.perform_create(serializer)
        return APISuccess.created(data=serializer.data)

    @extend_schema(tags=['categories'], summary='Retrieve category details')
    def retrieve(self, request, *args, **kwargs):
        instance = self.get_object()
        if instance.user != request.user and not instance.is_default:
            return Response(status=status.HTTP_403_FORBIDDEN)
        serializer = self.get_serializer(instance)
        return APISuccess.response(data=serializer.data)

    @extend_schema(tags=['categories'], summary='Update category details')
    def update(self, request, *args, **kwargs):
        instance = self.get_object()
        if instance.is_default:
            return Response(
                {'success': False, 'error': {'code': 'forbidden', 'message': 'Cannot update default categories'}},
                status=status.HTTP_403_FORBIDDEN
            )
        return super().update(request, *args, **kwargs)

    @extend_schema(tags=['categories'], summary='Delete a category')
    def destroy(self, request, *args, **kwargs):
        instance = self.get_object()
        if instance.is_default:
            return Response(
                {'success': False, 'error': {'code': 'forbidden', 'message': 'Cannot delete default categories'}},
                status=status.HTTP_403_FORBIDDEN
            )
        self.perform_destroy(instance)
        return APISuccess.deleted(message='Category deleted.')
