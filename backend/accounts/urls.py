"""
URL patterns for the accounts app.
Maps to Flutter's ApiEndpoints auth constants.
"""
from django.urls import path
from .views import (
    RegisterView,
    LoginView,
    GoogleLoginView,
    LogoutView,
    CustomTokenRefreshView,
    ChangePasswordView,
    ForgotPasswordView,
    PasswordResetConfirmView,
    DeleteAccountView,
)

app_name = 'accounts'

urlpatterns = [
    # POST /api/v1/auth/register/
    path('register/', RegisterView.as_view(), name='register'),
    # POST /api/v1/auth/login/
    path('login/', LoginView.as_view(), name='login'),
    path('google/', GoogleLoginView.as_view(), name='google-login'),
    # POST /api/v1/auth/logout/
    path('logout/', LogoutView.as_view(), name='logout'),
    # POST /api/v1/auth/token/refresh/
    path('token/refresh/', CustomTokenRefreshView.as_view(), name='token-refresh'),
    # POST /api/v1/auth/password/change/
    path('password/change/', ChangePasswordView.as_view(), name='password-change'),
    # POST /api/v1/auth/password/reset/
    path('password/reset/', ForgotPasswordView.as_view(), name='password-reset'),
    # POST /api/v1/auth/password/reset/confirm/
    path('password/reset/confirm/', PasswordResetConfirmView.as_view(), name='password-reset-confirm'),
    # DELETE /api/v1/auth/delete/
    path('delete/', DeleteAccountView.as_view(), name='delete-account'),
]
