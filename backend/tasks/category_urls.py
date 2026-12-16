"""
URLs for categories app.
"""
from django.urls import path, include
from rest_framework.routers import DefaultRouter
from .views import CategoryViewSet

router = DefaultRouter()
router.register('', CategoryViewSet, basename='category')

urlpatterns = [
    # GET /api/v1/categories/
    # POST /api/v1/categories/
    # GET/PUT/PATCH/DELETE /api/v1/categories/<id>/
    path('', include(router.urls)),
]
