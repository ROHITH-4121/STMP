"""
Main URL configuration for Smart Task Manager Pro API.
"""
from django.contrib import admin
from django.http import JsonResponse
from django.urls import path, include
from django.conf import settings
from django.conf.urls.static import static
from drf_spectacular.views import (
    SpectacularAPIView,
    SpectacularSwaggerView,
    SpectacularRedocView,
)


# Admin customisation
admin.site.site_header = "Smart Task Manager Pro"
admin.site.site_title = "STM Pro Admin"
admin.site.index_title = "Welcome to STM Pro Administration"


def health_check(_request):
    """Lightweight liveness endpoint for Render's HTTP health checks."""
    return JsonResponse({'status': 'ok'})


urlpatterns = [
    path('health-check', health_check, name='health-check'),

    # Django Admin
    path('admin/', admin.site.urls),

    # API Schema & Docs
    path('api/schema/', SpectacularAPIView.as_view(), name='schema'),
    path('api/docs/', SpectacularSwaggerView.as_view(url_name='schema'), name='swagger-ui'),
    path('api/redoc/', SpectacularRedocView.as_view(url_name='schema'), name='redoc'),

    # API v1 Routes
    path('api/v1/auth/', include('accounts.urls')),
    path('api/v1/profile/', include('profile_app.urls')),
    path('api/v1/tasks/', include('tasks.urls')),
    path('api/v1/planner/', include('planner.urls')),
    path('api/v1/notifications/', include('notifications.urls')),
    path('api/v1/statistics/', include('statistics_app.urls')),
    path('api/v1/settings/', include('profile_app.settings_urls')),
    path('api/v1/categories/', include('tasks.category_urls')),
    path('api/v1/habits/', include('planner.habit_urls')),
]

# Serve media files in development
if settings.DEBUG:
    urlpatterns += static(settings.MEDIA_URL, document_root=settings.MEDIA_ROOT)
