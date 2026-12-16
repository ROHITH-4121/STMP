"""
Views for AI Planner: PlannerSettings, Schedule Generation, ScheduleEntries, Habits,
AI Insights, and Smart Rescheduling.
"""
import datetime
from django.utils import timezone
from rest_framework import status, viewsets
from rest_framework.views import APIView
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from django_filters.rest_framework import DjangoFilterBackend
from rest_framework.filters import SearchFilter
from drf_spectacular.utils import extend_schema

from common.exceptions import APISuccess
from common.permissions import IsOwner
from tasks.models import Task
from .models import PlannerSettings, ScheduleEntry, Habit, PlannerInsight
from .serializers import (
    PlannerSettingsSerializer,
    ScheduleEntrySerializer,
    HabitSerializer,
    PlannerInsightSerializer,
)


# ─────────────────────────────────────────────────────────────────────────────
# Planner Settings  →  GET/PUT/PATCH /api/v1/planner/settings/
# ─────────────────────────────────────────────────────────────────────────────
class PlannerSettingsView(APIView):
    permission_classes = [IsAuthenticated]

    def _get_settings(self, user):
        settings_obj, _ = PlannerSettings.objects.get_or_create(user=user)
        return settings_obj

    @extend_schema(tags=['planner'], summary='Get planner settings')
    def get(self, request):
        settings_obj = self._get_settings(request.user)
        serializer = PlannerSettingsSerializer(settings_obj)
        return APISuccess.response(data=serializer.data)

    @extend_schema(tags=['planner'], summary='Update planner settings', request=PlannerSettingsSerializer)
    def put(self, request):
        settings_obj = self._get_settings(request.user)
        serializer = PlannerSettingsSerializer(settings_obj, data=request.data)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return APISuccess.response(data=serializer.data, message='Planner settings updated.')

    @extend_schema(tags=['planner'], summary='Partially update planner settings', request=PlannerSettingsSerializer)
    def patch(self, request):
        settings_obj = self._get_settings(request.user)
        serializer = PlannerSettingsSerializer(settings_obj, data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return APISuccess.response(data=serializer.data, message='Planner settings updated.')


# ─────────────────────────────────────────────────────────────────────────────
def _parse_time(val):
    if isinstance(val, str):
        parts = val.split(':')
        if len(parts) >= 2:
            h = int(parts[0])
            m = int(parts[1])
            s = int(parts[2]) if len(parts) > 2 else 0
            return datetime.time(h, m, s)
    return val


def _build_full_schedule(user, settings_obj, target_date):
    """
    Build a complete lifestyle-aware daily schedule using all PlannerSettings fields.
    Returns list of unsaved ScheduleEntry instances.
    """
    generated_entries = []

    today = target_date
    wake_time_val = _parse_time(settings_obj.wake_time)
    sleep_time_val = _parse_time(settings_obj.sleep_time)

    wake_time_dt = timezone.make_aware(
        datetime.datetime.combine(today, wake_time_val)
    )
    sleep_dt = timezone.make_aware(
        datetime.datetime.combine(today, sleep_time_val)
    )
    # Handle sleep time past midnight
    if sleep_dt <= wake_time_dt:
        sleep_dt += datetime.timedelta(days=1)

    currentTime = wake_time_dt  # rename variable for consistency
    current_time = wake_time_dt

    def add_block(title, duration_mins, category, entry_type, priority='Medium', difficulty='Low'):
        nonlocal current_time
        end = current_time + datetime.timedelta(minutes=duration_mins)
        if duration_mins <= 0:
            return None
        if end > sleep_dt:
            return None
        entry = ScheduleEntry(
            user=user,
            title=title,
            start_time=current_time,
            end_time=end,
            category=category,
            entry_type=entry_type,
            priority=priority,
            difficulty=difficulty,
        )
        generated_entries.append(entry)
        current_time = end
        return entry

    # 1. Wake up routine
    add_block('Wake Up & Refresh', 10, 'Routine', 'wake_up')

    # 2. Water reminder after wake
    if settings_obj.remind_water:
        add_block('Drink Water 💧', 5, 'Health', 'reminder')

    # 3. Morning stretching
    if settings_obj.remind_stretching:
        add_block('Morning Stretch 🧘', 10, 'Health', 'reminder')

    # 4. Exercise (morning)
    if settings_obj.exercise_minutes > 0:
        add_block('Exercise Session 💪', settings_obj.exercise_minutes, 'Fitness', 'task', priority='High')

    # 5. Bath + Getting Ready
    if settings_obj.bath_minutes > 0:
        add_block('Bath & Freshen Up', settings_obj.bath_minutes, 'Personal', 'task')
    if settings_obj.ready_minutes > 0:
        add_block('Getting Ready', settings_obj.ready_minutes, 'Personal', 'task')

    # 6. Breakfast
    if settings_obj.breakfast_minutes > 0:
        add_block('Breakfast 🍳', settings_obj.breakfast_minutes, 'Health', 'meal')

    # 7. Meditation
    if settings_obj.meditation_minutes > 0:
        add_block('Meditation 🧘', settings_obj.meditation_minutes, 'Personal', 'task')

    # 8. Work / College block
    working_days = settings_obj.get_working_days()
    is_working_day = today.isoweekday() in working_days
    has_work_today = is_working_day or settings_obj.work_on_weekends

    work_category = 'Study' if settings_obj.work_mode == 'College' else 'Work'
    work_session_title = 'College Classes 📚' if settings_obj.work_mode == 'College' else 'Deep Focus Work 💼'

    leave_time_val = _parse_time(settings_obj.leave_time)
    return_time_val = _parse_time(settings_obj.return_time)

    leave_dt = timezone.make_aware(
        datetime.datetime.combine(today, leave_time_val)
    )
    return_dt = timezone.make_aware(
        datetime.datetime.combine(today, return_time_val)
    )

    if has_work_today and leave_dt > current_time:
        # Free time before commute
        free_before = int((leave_dt - current_time).total_seconds() // 60)
        if free_before > 30:
            add_block('Personal Development / Reading 📖', min(free_before - 10, 60), 'Personal', 'task')

        # Commute to work
        if settings_obj.commute_minutes > 0 and settings_obj.work_mode != 'Home':
            add_block('Commute to Work/College 🚌', settings_obj.commute_minutes, 'Routine', 'commute')
        else:
            current_time = leave_dt

        # Morning work session
        work_dur = int((return_dt - current_time).total_seconds() // 60)
        half_work = work_dur // 2

        if half_work > 0:
            add_block(f'{work_session_title} (Morning)', half_work, work_category, 'work_session', priority='High', difficulty='High')

        # Lunch break (mid work)
        if settings_obj.lunch_minutes > 0:
            add_block('Lunch Break 🍱', settings_obj.lunch_minutes, 'Health', 'meal')

        # Water reminder mid-day
        if settings_obj.remind_water:
            add_block('Drink Water 💧', 5, 'Health', 'reminder')

        # Afternoon work session
        remaining_work = int((return_dt - current_time).total_seconds() // 60)
        if remaining_work > 15:
            add_block(f'{work_session_title} (Afternoon)', remaining_work, work_category, 'work_session', priority='High', difficulty='Medium')

        # Commute home
        if settings_obj.commute_minutes > 0 and settings_obj.work_mode != 'Home':
            add_block('Commute Home 🏠', settings_obj.commute_minutes, 'Routine', 'commute')
        else:
            current_time = return_dt

    else:
        # No work today — WFH/weekend free schedule
        if settings_obj.lunch_minutes > 0:
            lunch_target = timezone.make_aware(
                datetime.datetime.combine(today, datetime.time(13, 0))
            )
            free_before_lunch = int((lunch_target - current_time).total_seconds() // 60)
            if free_before_lunch > 30:
                add_block('Personal Work / Study 📖', free_before_lunch, work_category, 'work_session', priority='Medium')
            if current_time <= lunch_target:
                current_time = lunch_target
            add_block('Lunch Break 🍱', settings_obj.lunch_minutes, 'Health', 'meal')

    # 9. Get user's pending tasks and schedule in free time blocks
    tasks = Task.objects.filter(
        user=user,
        is_completed=False,
    ).order_by('-priority', 'due_date')[:8]

    for task in tasks:
        duration = settings_obj.focus_duration
        remaining = int((sleep_dt - current_time).total_seconds() // 60)
        if remaining < duration:
            break

        task_entry = ScheduleEntry(
            user=user,
            title=f'Focus: {task.title}',
            start_time=current_time,
            end_time=current_time + datetime.timedelta(minutes=duration),
            category=task.category if task.category in [c[0] for c in ScheduleEntry.CATEGORY_CHOICES] else 'General',
            entry_type='task',
            task_relation=task,
            task_id_str=str(task.id),
            priority=task.priority,
            difficulty='Medium',
        )
        generated_entries.append(task_entry)
        current_time += datetime.timedelta(minutes=duration)

        # Short break after each task
        break_dur = settings_obj.break_duration
        if break_dur > 0 and int((sleep_dt - current_time).total_seconds() // 60) >= break_dur:
            add_block('Short Break ☕', break_dur, 'Personal', 'break')

        # Water reminder every 2 hours of focus
        if settings_obj.remind_water:
            elapsed = int((current_time - wake_time_dt).total_seconds() // 60)
            if elapsed % 120 < 15:
                add_block('Drink Water 💧', 5, 'Health', 'reminder')

    # 10. Goal-based sessions (inject into remaining time)
    goal_sessions = {
        'Learn Programming': ('Coding Practice 👨‍💻', 'Study', 60),
        'Improve Coding': ('Coding Practice 👨‍💻', 'Study', 60),
        'Learn AI': ('AI Study Session 🤖', 'Study', 60),
        'Prepare for Exams': ('Exam Preparation 📚', 'Study', 90),
        'Reading': ('Reading Session 📖', 'Personal', 30),
        'Meditation': ('Meditation Practice 🧘', 'Personal', 20),
        'Gym': ('Gym Workout 🏋️', 'Fitness', 60),
        'Weight Loss': ('Workout / Cardio 🏃', 'Fitness', 45),
        'Gain Muscle': ('Strength Training 💪', 'Fitness', 60),
        'Personal Projects': ('Personal Project Work 🚀', 'Work', 60),
        'Reduce Screen Time': ('Digital Detox / Walk 🌿', 'Health', 30),
        'Improve Sleep': ('Wind Down Routine 🌙', 'Personal', 20),
    }

    for goal in (settings_obj.goals or []):
        if goal in goal_sessions:
            title, cat, dur = goal_sessions[goal]
            remaining = int((sleep_dt - current_time).total_seconds() // 60)
            if remaining >= dur + 15:
                add_block(title, dur, cat, 'task', priority='Medium', difficulty='Medium')

    # 11. Evening: Reading
    if settings_obj.reading_minutes > 0:
        remaining = int((sleep_dt - current_time).total_seconds() // 60)
        if remaining > settings_obj.reading_minutes + 60:
            add_block('Evening Reading 📖', settings_obj.reading_minutes, 'Personal', 'task')

    # 12. Family time
    if settings_obj.family_time_minutes > 0:
        remaining = int((sleep_dt - current_time).total_seconds() // 60)
        if remaining > settings_obj.family_time_minutes + 30:
            add_block('Family Time ❤️', settings_obj.family_time_minutes, 'Personal', 'task')

    # 13. Dinner
    dinner_target = timezone.make_aware(datetime.datetime.combine(today, datetime.time(19, 30)))
    if current_time < dinner_target and int((dinner_target - current_time).total_seconds() // 60) > 0:
        current_time = dinner_target
    if settings_obj.dinner_minutes > 0:
        remaining = int((sleep_dt - current_time).total_seconds() // 60)
        if remaining > settings_obj.dinner_minutes:
            add_block('Dinner 🍽️', settings_obj.dinner_minutes, 'Health', 'meal')

    # 14. Stretching reminder
    if settings_obj.remind_stretching:
        remaining = int((sleep_dt - current_time).total_seconds() // 60)
        if remaining > 20:
            add_block('Evening Stretch 🧘', 10, 'Health', 'reminder')

    # 15. Wind down + Plan tomorrow
    remaining = int((sleep_dt - current_time).total_seconds() // 60)
    if remaining > 30:
        add_block('Plan Tomorrow & Wind Down 📝', min(remaining - 15, 20), 'Personal', 'reminder')

    # 16. Sleep reminder
    if settings_obj.remind_sleep:
        remaining = int((sleep_dt - current_time).total_seconds() // 60)
        if remaining > 15:
            add_block('Prepare for Sleep 🌙', min(remaining, 15), 'Health', 'reminder')

    # 17. Sleep block
    generated_entries.append(ScheduleEntry(
        user=user,
        title='Sleep 💤',
        start_time=sleep_dt,
        end_time=sleep_dt + datetime.timedelta(hours=7, minutes=30),
        category='Health',
        entry_type='sleep',
        priority='High',
        difficulty='Low',
    ))

    return generated_entries


# ─────────────────────────────────────────────────────────────────────────────
# Generate Schedule  →  POST /api/v1/planner/generate/
# ─────────────────────────────────────────────────────────────────────────────
class GenerateScheduleView(APIView):
    permission_classes = [IsAuthenticated]

    @extend_schema(
        tags=['planner'],
        summary='Generate full AI daily schedule',
        description='Generates a lifestyle-aware schedule using all planner settings, tasks, habits, goals, and routines.'
    )
    def post(self, request):
        user = request.user
        settings_obj, _ = PlannerSettings.objects.get_or_create(user=user)

        # Apply any incoming settings overrides from Flutter
        incoming = request.data
        if incoming:
            serializer = PlannerSettingsSerializer(settings_obj, data=incoming, partial=True)
            if serializer.is_valid():
                serializer.save()
                settings_obj.refresh_from_db()

        # Clear existing incomplete auto schedule entries for today
        today = timezone.localtime(timezone.now()).date()
        start_of_day = timezone.make_aware(datetime.datetime.combine(today, datetime.time.min))
        end_of_day = timezone.make_aware(datetime.datetime.combine(today, datetime.time.max))

        ScheduleEntry.objects.filter(
            user=user,
            start_time__range=(start_of_day, end_of_day),
            is_completed=False
        ).delete()

        # Build full schedule
        entries = _build_full_schedule(user, settings_obj, today)

        # Bulk create
        created = ScheduleEntry.objects.bulk_create(entries)

        # Generate AI insights
        _refresh_insights(user, today, created)

        serializer = ScheduleEntrySerializer(created, many=True)
        return APISuccess.response(
            data=serializer.data,
            message='Smart daily schedule generated successfully.'
        )


# ─────────────────────────────────────────────────────────────────────────────
# Regenerate Schedule  →  POST /api/v1/planner/regenerate/
# ─────────────────────────────────────────────────────────────────────────────
class RegenerateScheduleView(APIView):
    permission_classes = [IsAuthenticated]

    @extend_schema(tags=['planner'], summary='Regenerate schedule for a specific date')
    def post(self, request):
        user = request.user
        settings_obj, _ = PlannerSettings.objects.get_or_create(user=user)

        date_str = request.data.get('date')
        if date_str:
            try:
                target_date = datetime.datetime.strptime(date_str, '%Y-%m-%d').date()
            except ValueError:
                target_date = timezone.localtime(timezone.now()).date()
        else:
            target_date = timezone.localtime(timezone.now()).date()

        start_of_day = timezone.make_aware(datetime.datetime.combine(target_date, datetime.time.min))
        end_of_day = timezone.make_aware(datetime.datetime.combine(target_date, datetime.time.max))

        ScheduleEntry.objects.filter(
            user=user,
            start_time__range=(start_of_day, end_of_day),
            is_completed=False
        ).delete()

        entries = _build_full_schedule(user, settings_obj, target_date)
        created = ScheduleEntry.objects.bulk_create(entries)
        serializer = ScheduleEntrySerializer(created, many=True)
        return APISuccess.response(data=serializer.data, message='Schedule regenerated.')


# ─────────────────────────────────────────────────────────────────────────────
# AI Insights helper
# ─────────────────────────────────────────────────────────────────────────────
def _refresh_insights(user, date, schedule_entries):
    """Generate and save AI insights based on schedule composition."""
    task_entries = [e for e in schedule_entries if e.entry_type == 'task']
    total = len(task_entries)

    insights = []

    # Time-of-day based
    morning_tasks = sum(1 for e in task_entries if e.start_time.hour < 12)
    afternoon_tasks = sum(1 for e in task_entries if 12 <= e.start_time.hour < 17)
    evening_tasks = sum(1 for e in task_entries if e.start_time.hour >= 17)

    if morning_tasks >= afternoon_tasks and morning_tasks >= evening_tasks:
        insights.append("Your most productive sessions are scheduled in the morning. Great alignment with peak focus hours! 🌅")
    elif afternoon_tasks > morning_tasks:
        insights.append("You have heavy afternoon scheduling today. Make sure to take breaks to maintain focus. ☕")
    if evening_tasks > 3:
        insights.append("You have many evening tasks. Consider moving some to morning for better energy alignment. 🌙")

    # Workload analysis
    if total > 8:
        insights.append(f"Today's schedule is quite intense with {total} task blocks. Consider removing 1-2 lower priority items. ⚡")
    elif total < 3:
        insights.append("Today's task load is light. Great opportunity to tackle a stretch goal! 🚀")

    # Health blocks
    has_exercise = any(e.entry_type == 'task' and e.category == 'Fitness' for e in schedule_entries)
    has_water = any('Water' in e.title for e in schedule_entries)
    has_meal = sum(1 for e in schedule_entries if e.entry_type == 'meal')

    if not has_exercise:
        insights.append("No exercise scheduled today. Even a 15-minute walk boosts focus significantly. 🏃")
    if not has_water:
        insights.append("No hydration reminders today. Aim for 8 glasses of water throughout the day. 💧")
    if has_meal < 2:
        insights.append("Your schedule is missing meal breaks. Regular meals maintain energy and concentration. 🍽️")

    # Generic motivational insight
    insights.append("You complete tasks faster in your first 2 hours after waking — protect this time for critical work. ⏰")

    # Save/update insight record
    PlannerInsight.objects.update_or_create(
        user=user,
        date=date,
        defaults={
            'insights': insights,
            'tasks_scheduled': total,
            'tasks_completed': 0,
            'productivity_score': 0,
        }
    )


# ─────────────────────────────────────────────────────────────────────────────
# Planner Insights  →  GET /api/v1/planner/insights/
# ─────────────────────────────────────────────────────────────────────────────
class PlannerInsightsView(APIView):
    permission_classes = [IsAuthenticated]

    @extend_schema(tags=['planner'], summary='Get AI coaching insights for today')
    def get(self, request):
        today = timezone.localtime(timezone.now()).date()
        insight, created = PlannerInsight.objects.get_or_create(
            user=request.user,
            date=today,
            defaults={'insights': [], 'tasks_scheduled': 0, 'tasks_completed': 0}
        )
        serializer = PlannerInsightSerializer(insight)
        return APISuccess.response(data=serializer.data)

    @extend_schema(tags=['planner'], summary='Update productivity score for today')
    def patch(self, request):
        today = timezone.localtime(timezone.now()).date()
        insight, _ = PlannerInsight.objects.get_or_create(
            user=request.user,
            date=today,
            defaults={'insights': [], 'tasks_scheduled': 0, 'tasks_completed': 0}
        )
        score = request.data.get('productivityScore', insight.productivity_score)
        completed = request.data.get('tasksCompleted', insight.tasks_completed)
        insight.productivity_score = score
        insight.tasks_completed = completed
        insight.save(update_fields=['productivity_score', 'tasks_completed', 'updated_at'])
        serializer = PlannerInsightSerializer(insight)
        return APISuccess.response(data=serializer.data, message='Insight updated.')


# ─────────────────────────────────────────────────────────────────────────────
# Schedule Entries  →  /api/v1/planner/schedule/
# ─────────────────────────────────────────────────────────────────────────────
class ScheduleEntryViewSet(viewsets.ModelViewSet):
    permission_classes = [IsAuthenticated, IsOwner]
    serializer_class = ScheduleEntrySerializer

    def get_queryset(self):
        qs = ScheduleEntry.objects.filter(user=self.request.user)
        date_str = self.request.query_params.get('date')
        if date_str:
            try:
                target_date = datetime.datetime.strptime(date_str, '%Y-%m-%d').date()
                start_of_day = timezone.make_aware(datetime.datetime.combine(target_date, datetime.time.min))
                end_of_day = timezone.make_aware(datetime.datetime.combine(target_date, datetime.time.max))
                qs = qs.filter(start_time__range=(start_of_day, end_of_day))
            except ValueError:
                pass
        return qs

    def perform_create(self, serializer):
        serializer.save(user=self.request.user)

    @extend_schema(tags=['planner'], summary='List daily schedule entries')
    def list(self, request, *args, **kwargs):
        queryset = self.get_queryset()
        serializer = self.get_serializer(queryset, many=True)
        return APISuccess.response(data=serializer.data)

    @extend_schema(tags=['planner'], summary='Create a schedule entry manually')
    def create(self, request, *args, **kwargs):
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        self.perform_create(serializer)
        return APISuccess.created(data=serializer.data)

    @extend_schema(tags=['planner'], summary='Get schedule entry details')
    def retrieve(self, request, *args, **kwargs):
        instance = self.get_object()
        serializer = self.get_serializer(instance)
        return APISuccess.response(data=serializer.data)

    @extend_schema(tags=['planner'], summary='Update schedule entry details')
    def update(self, request, *args, **kwargs):
        partial = kwargs.pop('partial', False)
        instance = self.get_object()
        serializer = self.get_serializer(instance, data=request.data, partial=partial)
        serializer.is_valid(raise_exception=True)
        self.perform_update(serializer)
        return APISuccess.response(data=serializer.data, message='Schedule entry updated.')

    @extend_schema(tags=['planner'], summary='Partially update schedule entry details')
    def partial_update(self, request, *args, **kwargs):
        return super().partial_update(request, *args, **kwargs)

    @extend_schema(tags=['planner'], summary='Delete schedule entry')
    def destroy(self, request, *args, **kwargs):
        instance = self.get_object()
        self.perform_destroy(instance)
        return APISuccess.deleted(message='Schedule entry deleted.')


# ─────────────────────────────────────────────────────────────────────────────
# Habits ViewSet  →  /api/v1/habits/
# ─────────────────────────────────────────────────────────────────────────────
class HabitViewSet(viewsets.ModelViewSet):
    permission_classes = [IsAuthenticated, IsOwner]
    serializer_class = HabitSerializer
    filter_backends = [DjangoFilterBackend, SearchFilter]
    filterset_fields = ['category', 'is_completed_today']
    search_fields = ['title']

    def get_queryset(self):
        return Habit.objects.filter(user=self.request.user)

    def perform_create(self, serializer):
        serializer.save(user=self.request.user)

    @extend_schema(tags=['habits'], summary='List all habits')
    def list(self, request, *args, **kwargs):
        queryset = self.get_queryset()
        serializer = self.get_serializer(queryset, many=True)
        return APISuccess.response(data=serializer.data)

    @extend_schema(tags=['habits'], summary='Create a new habit')
    def create(self, request, *args, **kwargs):
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        self.perform_create(serializer)
        return APISuccess.created(data=serializer.data)

    @extend_schema(tags=['habits'], summary='Get habit details')
    def retrieve(self, request, *args, **kwargs):
        instance = self.get_object()
        serializer = self.get_serializer(instance)
        return APISuccess.response(data=serializer.data)

    @extend_schema(tags=['habits'], summary='Update habit details')
    def update(self, request, *args, **kwargs):
        partial = kwargs.pop('partial', False)
        instance = self.get_object()
        serializer = self.get_serializer(instance, data=request.data, partial=partial)
        serializer.is_valid(raise_exception=True)
        self.perform_update(serializer)
        return APISuccess.response(data=serializer.data, message='Habit updated.')

    @extend_schema(tags=['habits'], summary='Delete habit')
    def destroy(self, request, *args, **kwargs):
        instance = self.get_object()
        self.perform_destroy(instance)
        return APISuccess.deleted(message='Habit deleted.')
