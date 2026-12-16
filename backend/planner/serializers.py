"""
Serializers for Planner settings, Schedule entries, Habits, and AI Insights.
Exposes fields in camelCase to match Flutter's deserialization hooks.
"""
from rest_framework import serializers
from .models import PlannerSettings, ScheduleEntry, Habit, PlannerInsight
from tasks.models import Task


class PlannerSettingsSerializer(serializers.ModelSerializer):
    # ── Personal Info ──────────────────────────────────────────────────────
    occupation = serializers.CharField(required=False, default='', allow_blank=True)
    userType = serializers.CharField(source='user_type', required=False, default='professional')
    timezoneStr = serializers.CharField(source='timezone_str', required=False, default='UTC')

    # ── Daily Times ───────────────────────────────────────────────────────
    wakeUpTime = serializers.TimeField(source='wake_time')
    sleepTime = serializers.TimeField(source='sleep_time')
    leaveTime = serializers.TimeField(source='leave_time', required=False)
    returnTime = serializers.TimeField(source='return_time', required=False)

    # ── Work Settings ─────────────────────────────────────────────────────
    workMode = serializers.CharField(source='work_mode', required=False, default='Office')
    workOnWeekends = serializers.BooleanField(source='work_on_weekends', required=False, default=False)
    workingDays = serializers.JSONField(source='working_days', required=False, default=list)
    commuteMinutes = serializers.IntegerField(source='commute_minutes', required=False, default=30)

    # ── Meal Durations ───────────────────────────────────────────────────
    breakfastMinutes = serializers.IntegerField(source='breakfast_minutes', required=False, default=30)
    lunchMinutes = serializers.IntegerField(source='lunch_minutes', required=False, default=45)
    dinnerMinutes = serializers.IntegerField(source='dinner_minutes', required=False, default=45)

    # ── Morning Prep ──────────────────────────────────────────────────────
    bathMinutes = serializers.IntegerField(source='bath_minutes', required=False, default=20)
    readyMinutes = serializers.IntegerField(source='ready_minutes', required=False, default=15)

    # ── Lifestyle ─────────────────────────────────────────────────────────
    exerciseMinutes = serializers.IntegerField(source='exercise_minutes', required=False, default=45)
    meditationMinutes = serializers.IntegerField(source='meditation_minutes', required=False, default=15)
    readingMinutes = serializers.IntegerField(source='reading_minutes', required=False, default=30)
    familyTimeMinutes = serializers.IntegerField(source='family_time_minutes', required=False, default=60)
    entertainmentMinutes = serializers.IntegerField(source='entertainment_minutes', required=False, default=60)

    # ── Coaching Reminders ────────────────────────────────────────────────
    remindWater = serializers.BooleanField(source='remind_water', required=False, default=True)
    remindStretching = serializers.BooleanField(source='remind_stretching', required=False, default=True)
    remindExercise = serializers.BooleanField(source='remind_exercise', required=False, default=True)
    remindMedication = serializers.BooleanField(source='remind_medication', required=False, default=False)
    remindSleep = serializers.BooleanField(source='remind_sleep', required=False, default=True)

    # ── Productivity ──────────────────────────────────────────────────────
    peakProductivity = serializers.CharField(source='peak_productivity', required=False, default='Morning')
    focusDuration = serializers.IntegerField(source='focus_duration', required=False, default=45)
    shortBreakDuration = serializers.IntegerField(source='short_break_duration', required=False, default=5)
    longBreakDuration = serializers.IntegerField(source='long_break_duration', required=False, default=15)
    breakDuration = serializers.IntegerField(source='break_duration', required=False, default=10)

    # ── Goals ─────────────────────────────────────────────────────────────
    goals = serializers.JSONField(required=False, default=list)

    # ── Legacy fields ─────────────────────────────────────────────────────
    workStartTime = serializers.TimeField(source='work_start_time', required=False)
    workEndTime = serializers.TimeField(source='work_end_time', required=False)
    dailyGoals = serializers.IntegerField(source='daily_goals', required=False, default=3)
    weeklyGoals = serializers.IntegerField(source='weekly_goals', required=False, default=15)

    class Meta:
        model = PlannerSettings
        fields = [
            'occupation', 'userType', 'timezoneStr',
            'wakeUpTime', 'sleepTime', 'leaveTime', 'returnTime',
            'workMode', 'workOnWeekends', 'workingDays', 'commuteMinutes',
            'breakfastMinutes', 'lunchMinutes', 'dinnerMinutes',
            'bathMinutes', 'readyMinutes',
            'exerciseMinutes', 'meditationMinutes', 'readingMinutes',
            'familyTimeMinutes', 'entertainmentMinutes',
            'remindWater', 'remindStretching', 'remindExercise',
            'remindMedication', 'remindSleep',
            'peakProductivity', 'focusDuration', 'shortBreakDuration',
            'longBreakDuration', 'breakDuration', 'goals',
            'workStartTime', 'workEndTime', 'dailyGoals', 'weeklyGoals',
        ]


class ScheduleEntrySerializer(serializers.ModelSerializer):
    startTime = serializers.DateTimeField(source='start_time')
    endTime = serializers.DateTimeField(source='end_time')
    type = serializers.CharField(source='entry_type')
    isCompleted = serializers.BooleanField(source='is_completed', required=False, default=False)
    taskId = serializers.CharField(source='task_id_str', required=False, allow_null=True)

    class Meta:
        model = ScheduleEntry
        fields = [
            'id', 'title', 'startTime', 'endTime', 'category', 'type',
            'isCompleted', 'taskId', 'priority', 'difficulty'
        ]

    def create(self, validated_data):
        request = self.context.get('request')
        if request and request.user.is_authenticated:
            validated_data['user'] = request.user
            task_id = validated_data.get('task_id_str')
            if task_id:
                task_obj = Task.objects.filter(user=request.user, id=task_id).first()
                if task_obj:
                    validated_data['task_relation'] = task_obj
        return super().create(validated_data)

    def update(self, instance, validated_data):
        task_id = validated_data.get('task_id_str')
        if task_id:
            task_obj = Task.objects.filter(user=instance.user, id=task_id).first()
            if task_obj:
                validated_data['task_relation'] = task_obj
        return super().update(instance, validated_data)


class HabitSerializer(serializers.ModelSerializer):
    targetMinutes = serializers.IntegerField(source='target_minutes')
    completedStreakDays = serializers.IntegerField(source='completed_streak_days', required=False, default=0)
    isCompletedToday = serializers.BooleanField(source='is_completed_today', required=False, default=False)

    class Meta:
        model = Habit
        fields = ['id', 'title', 'category', 'targetMinutes', 'completedStreakDays', 'isCompletedToday']

    def create(self, validated_data):
        request = self.context.get('request')
        if request and request.user.is_authenticated:
            validated_data['user'] = request.user
        return super().create(validated_data)


class PlannerInsightSerializer(serializers.ModelSerializer):
    productivityScore = serializers.IntegerField(source='productivity_score', read_only=True)
    tasksCompleted = serializers.IntegerField(source='tasks_completed', read_only=True)
    tasksScheduled = serializers.IntegerField(source='tasks_scheduled', read_only=True)

    class Meta:
        model = PlannerInsight
        fields = ['id', 'date', 'insights', 'productivityScore', 'tasksCompleted', 'tasksScheduled']
        read_only_fields = ['id', 'date']
