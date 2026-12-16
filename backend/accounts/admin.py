"""
Django Admin configuration for accounts app.
"""
from django.contrib import admin
from django.contrib.auth.admin import UserAdmin
from django.utils.html import format_html
from .models import CustomUser, PasswordResetToken, EmailVerificationToken


@admin.register(CustomUser)
class CustomUserAdmin(UserAdmin):
    model = CustomUser
    list_display = [
        'email', 'name', 'is_active', 'is_verified',
        'is_staff', 'created_at', 'last_login',
    ]
    list_filter = ['is_active', 'is_verified', 'is_staff', 'is_superuser', 'created_at']
    search_fields = ['email', 'name']
    ordering = ['-created_at']
    readonly_fields = ['id', 'created_at', 'updated_at', 'last_login', 'last_login_ip']

    fieldsets = (
        ('Account', {'fields': ('id', 'email', 'password')}),
        ('Personal Info', {'fields': ('name',)}),
        ('Status', {'fields': ('is_active', 'is_verified', 'is_staff', 'is_superuser')}),
        ('Activity', {'fields': ('last_login', 'last_login_ip', 'created_at', 'updated_at')}),
        ('Permissions', {'fields': ('groups', 'user_permissions')}),
    )

    add_fieldsets = (
        (None, {
            'classes': ('wide',),
            'fields': ('email', 'name', 'password1', 'password2', 'is_active', 'is_staff'),
        }),
    )

    def get_inline_instances(self, request, obj=None):
        return []


@admin.register(PasswordResetToken)
class PasswordResetTokenAdmin(admin.ModelAdmin):
    list_display = ['user', 'created_at', 'expires_at', 'is_used', 'is_expired_display']
    list_filter = ['is_used', 'created_at']
    search_fields = ['user__email']
    readonly_fields = ['id', 'token', 'created_at']

    def is_expired_display(self, obj):
        if obj.is_expired:
            return format_html('<span style="color:red;">Expired</span>')
        return format_html('<span style="color:green;">Valid</span>')
    is_expired_display.short_description = 'Status'


@admin.register(EmailVerificationToken)
class EmailVerificationTokenAdmin(admin.ModelAdmin):
    list_display = ['user', 'created_at', 'expires_at', 'is_used']
    list_filter = ['is_used']
    search_fields = ['user__email']
    readonly_fields = ['id', 'token', 'created_at']
