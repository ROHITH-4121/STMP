"""
Shared permission classes.
"""
from rest_framework.permissions import BasePermission, IsAuthenticated


class IsOwner(BasePermission):
    """
    Object-level permission to only allow owners of an object to access it.
    The object must have a 'user' attribute.
    """
    message = 'You do not have permission to access this resource.'

    def has_object_permission(self, request, view, obj):
        return obj.user == request.user


class IsOwnerOrReadOnly(BasePermission):
    """Allows read-only for authenticated users, write only for owners."""

    def has_object_permission(self, request, view, obj):
        from rest_framework.permissions import SAFE_METHODS
        if request.method in SAFE_METHODS:
            return True
        return obj.user == request.user
