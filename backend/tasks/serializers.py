"""
Serializers for Tasks, Categories, and Reminders.
Maps fields to camelCase to match the Flutter JSON expectations.
"""
from rest_framework import serializers
from .models import Category, Task, Reminder


class CategorySerializer(serializers.ModelSerializer):
    iconName = serializers.CharField(source='icon_name', required=False, default='folder')
    colorHex = serializers.CharField(source='color_hex', required=False, default='#2196F3')
    isDefault = serializers.BooleanField(source='is_default', required=False, default=False)

    class Meta:
        model = Category
        fields = ['id', 'name', 'iconName', 'colorHex', 'isDefault']

    def create(self, validated_data):
        request = self.context.get('request')
        if request and request.user.is_authenticated:
            validated_data['user'] = request.user
        return super().create(validated_data)


class TaskSerializer(serializers.ModelSerializer):
    # Clients generate stable UUIDs locally. Keep those IDs during bulk sync so
    # an upload followed by a pull updates the same task instead of creating a
    # second server-side copy under a new UUID.
    id = serializers.UUIDField(required=False)
    dueDate = serializers.DateTimeField(source='due_date')
    isCompleted = serializers.BooleanField(source='is_completed', required=False, default=False)
    createdAt = serializers.DateTimeField(source='created_at', read_only=True)
    reminderType = serializers.CharField(source='reminder_type', required=False, default='none')
    hasReminder = serializers.BooleanField(source='has_reminder', required=False, default=False)

    class Meta:
        model = Task
        fields = [
            'id', 'title', 'description', 'dueDate', 'priority',
            'category', 'isCompleted', 'createdAt', 'notes',
            'reminderType', 'hasReminder'
        ]

    def validate_priority(self, value):
        valid_priorities = [choice[0] for choice in Task.PRIORITY_CHOICES]
        if value not in valid_priorities:
            raise serializers.ValidationError(f"Priority must be one of {valid_priorities}")
        return value

    def validate_reminder_type(self, value):
        valid_types = [choice[0] for choice in Task.REMINDER_TYPE_CHOICES]
        if value not in valid_types:
            raise serializers.ValidationError(f"Reminder type must be one of {valid_types}")
        return value

    def create(self, validated_data):
        request = self.context.get('request')
        user = request.user if request else None
        
        # Link Category relation object if possible
        category_name = validated_data.get('category', 'General')
        category_obj = None
        if user and user.is_authenticated:
            validated_data['user'] = user
            category_obj = Category.objects.filter(user=user, name=category_name).first()
            if not category_obj:
                category_obj = Category.objects.filter(is_default=True, name=category_name).first()
        
        validated_data['category_relation'] = category_obj
        return super().create(validated_data)

    def update(self, instance, validated_data):
        category_name = validated_data.get('category')
        if category_name:
            user = instance.user
            category_obj = Category.objects.filter(user=user, name=category_name).first()
            if not category_obj:
                category_obj = Category.objects.filter(is_default=True, name=category_name).first()
            validated_data['category_relation'] = category_obj
        return super().update(instance, validated_data)


class ReminderSerializer(serializers.ModelSerializer):
    taskId = serializers.PrimaryKeyRelatedField(
        source='task',
        queryset=Task.objects.all()
    )
    scheduledTime = serializers.DateTimeField(source='scheduled_time')
    reminderType = serializers.CharField(source='reminder_type', required=False, default='one-time')
    isEnabled = serializers.BooleanField(source='is_enabled', required=False, default=True)
    voiceEnabled = serializers.BooleanField(source='voice_enabled', required=False, default=True)

    class Meta:
        model = Reminder
        fields = ['id', 'taskId', 'scheduledTime', 'reminderType', 'isEnabled', 'voiceEnabled']


class TaskBulkSyncSerializer(serializers.Serializer):
    tasks = TaskSerializer(many=True)

    def create(self, validated_data):
        request = self.context.get('request')
        user = request.user
        tasks_data = validated_data.get('tasks', [])
        created_updated_tasks = []

        for task_data in tasks_data:
            task_id = task_data.get('id')
            dueDate = task_data.get('due_date')
            title = task_data.get('title')

            # Look up Category
            category_name = task_data.get('category', 'General')
            category_obj = Category.objects.filter(user=user, name=category_name).first()
            if not category_obj:
                category_obj = Category.objects.filter(is_default=True, name=category_name).first()

            task_fields = {
                'user': user,
                'title': title,
                'description': task_data.get('description', ''),
                'due_date': dueDate,
                'priority': task_data.get('priority', 'Medium'),
                'category': category_name,
                'category_relation': category_obj,
                'is_completed': task_data.get('is_completed', False),
                'notes': task_data.get('notes', ''),
                'reminder_type': task_data.get('reminder_type', 'none'),
                'has_reminder': task_data.get('has_reminder', False),
            }

            task, created = Task.objects.update_or_create(
                id=task_id,
                user=user,
                defaults=task_fields
            )
            created_updated_tasks.append(task)

        return created_updated_tasks
