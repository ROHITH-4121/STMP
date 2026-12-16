import '../core/constants/hive_keys.dart';
import '../core/constants/app_constants.dart';
import '../core/errors/app_exception.dart';
import '../core/errors/logger.dart';
import '../models/user_model.dart';
import '../services/storage_service.dart';
import '../api/api_client.dart';

/// Repository responsible for all user / auth persistence and synchronization.
class UserRepository {
  static final UserRepository _instance = UserRepository._internal();
  factory UserRepository() => _instance;
  UserRepository._internal();

  static const String _tag = 'UserRepository';
  final StorageService _storage = StorageService();
  final ApiClient _apiClient = ApiClient();

  // ── Session ───────────────────────────────────────────────────────────

  bool get isAuthenticated =>
      _storage.readOrDefault<bool>(HiveKeys.isAuthenticated, false);

  // ── Load current user ─────────────────────────────────────────────────

  UserModel? loadCurrentUser() {
    final auth = _storage.readOrDefault<bool>(HiveKeys.isAuthenticated, false);
    if (!auth) return null;

    final email = _storage.read<String>(HiveKeys.userEmail);
    if (email == null) return null;

    return UserModel(
      id: email,
      name: _storage.readOrDefault<String>(HiveKeys.userName, email.split('@')[0]),
      email: email,
      profilePicturePath: _storage.read<String>(HiveKeys.profilePicturePath),
      timeFormat: _storage.readOrDefault<String>(HiveKeys.timeFormat, AppConstants.defaultTimeFormat),
      dateFormat: _storage.readOrDefault<String>(HiveKeys.dateFormat, AppConstants.defaultDateFormat),
      weekStartsOn: _storage.readOrDefault<String>(HiveKeys.weekStartsOn, AppConstants.defaultWeekStartsOn),
      timezone: _storage.readOrDefault<String>(HiveKeys.timezone, AppConstants.defaultTimezone),
      language: _storage.readOrDefault<String>(HiveKeys.language, AppConstants.defaultLanguage),
      isAuthenticated: true,
    );
  }

  // ── Login / Signup ────────────────────────────────────────────────────

  Future<UserModel> login(String email, String password) async {
    final normalizedEmail = email.toLowerCase().trim();
    if (normalizedEmail.isEmpty || password.length < 6) {
      throw const AuthException('Invalid credentials.', code: 'INVALID_CREDENTIALS');
    }

    try {
      final response = await _apiClient.login(normalizedEmail, password);
      final userData = response['user'];

      final user = UserModel(
        id: userData['id']?.toString() ?? normalizedEmail,
        name: userData['name']?.toString() ?? normalizedEmail.split('@')[0],
        email: normalizedEmail,
        profilePicturePath: userData['profilePicturePath']?.toString(),
        timeFormat: _storage.readOrDefault(
          HiveKeys.timeFormat,
          AppConstants.defaultTimeFormat,
          forUser: normalizedEmail,
        ),
        dateFormat: _storage.readOrDefault(
          HiveKeys.dateFormat,
          AppConstants.defaultDateFormat,
          forUser: normalizedEmail,
        ),
        weekStartsOn: _storage.readOrDefault(
          HiveKeys.weekStartsOn,
          AppConstants.defaultWeekStartsOn,
          forUser: normalizedEmail,
        ),
        timezone: _storage.readOrDefault(
          HiveKeys.timezone,
          AppConstants.defaultTimezone,
          forUser: normalizedEmail,
        ),
        language: _normalizeLanguage(_storage.readOrDefault(
          HiveKeys.language,
          AppConstants.defaultLanguage,
          forUser: normalizedEmail,
        )),
        isAuthenticated: true,
      );

      await _persistSession(user);
      
      // Attempt to load and sync actual profile from Django
      try {
        final profile = await _apiClient.getProfile();
        final rawLanguage = profile['language']?.toString();
        final syncedUser = user.copyWith(
          name: profile['name']?.toString(),
          profilePicturePath: profile['avatar_url']?.toString(),
          timeFormat: profile['time_format']?.toString(),
          dateFormat: profile['date_format']?.toString(),
          weekStartsOn: profile['week_starts_on']?.toString(),
          timezone: profile['timezone']?.toString(),
          language: rawLanguage != null ? _normalizeLanguage(rawLanguage) : null,
        );
        await _persistSession(syncedUser);
        AppLogger.info('User session initialized and synced from Django profile', tag: _tag);
        return syncedUser;
      } catch (e) {
        AppLogger.warning('Failed to sync profile immediately on login: $e', tag: _tag);
      }

      AppLogger.info('User logged in: $normalizedEmail', tag: _tag);
      return user;
    } catch (e) {
      AppLogger.error('Login request failed', exception: e, tag: _tag);
      throw AuthException('Login failed: ${e.toString()}', code: 'LOGIN_FAILURE', cause: e);
    }
  }

  Future<UserModel> loginWithGoogle(String idToken) async {
    try {
      final response = await _apiClient.loginWithGoogle(idToken);
      final userData = response['user'] as Map<String, dynamic>;
      final email = userData['email'].toString().toLowerCase().trim();
      final user = UserModel(
        id: userData['id']?.toString() ?? email,
        name: userData['name']?.toString() ?? email.split('@')[0],
        email: email,
        profilePicturePath: userData['avatar_url']?.toString(),
        timeFormat: _storage.readOrDefault(HiveKeys.timeFormat, AppConstants.defaultTimeFormat, forUser: email),
        dateFormat: _storage.readOrDefault(HiveKeys.dateFormat, AppConstants.defaultDateFormat, forUser: email),
        weekStartsOn: _storage.readOrDefault(HiveKeys.weekStartsOn, AppConstants.defaultWeekStartsOn, forUser: email),
        timezone: _storage.readOrDefault(HiveKeys.timezone, AppConstants.defaultTimezone, forUser: email),
        language: _normalizeLanguage(_storage.readOrDefault(HiveKeys.language, AppConstants.defaultLanguage, forUser: email)),
        isAuthenticated: true,
      );
      await _persistSession(user);
      return user;
    } catch (e) {
      throw AuthException('Google sign-in failed: $e', code: 'GOOGLE_LOGIN_FAILURE', cause: e);
    }
  }

  Future<UserModel> signup(String name, String email, String password) async {
    final normalizedEmail = email.toLowerCase().trim();
    if (name.trim().isEmpty || normalizedEmail.isEmpty || password.length < 6) {
      throw const AuthException('Please provide valid registration details.', code: 'INVALID_SIGNUP');
    }

    try {
      final response = await _apiClient.register(
        name: name.trim(),
        email: normalizedEmail,
        password: password,
      );
      final userData = response['user'];

      final user = UserModel(
        id: userData['id']?.toString() ?? normalizedEmail,
        name: name.trim(),
        email: normalizedEmail,
        isAuthenticated: true,
      );

      await _persistSession(user);
      await _storage.write(HiveKeys.userNameForEmail(normalizedEmail), name.trim());
      AppLogger.info('New user signed up: $normalizedEmail', tag: _tag);
      return user;
    } catch (e) {
      AppLogger.error('Signup request failed', exception: e, tag: _tag);
      throw AuthException('Signup failed: ${e.toString()}', code: 'SIGNUP_FAILURE', cause: e);
    }
  }

  Future<void> logout() async {
    try {
      await _apiClient.logout();
    } catch (e) {
      AppLogger.warning('Logout request to server failed: $e', tag: _tag);
    } finally {
      await _storage.clearSession();
      AppLogger.info('User logged out locally', tag: _tag);
    }
  }

  Future<void> deleteAccount() async {
    try {
      await _apiClient.deleteAccount();
    } catch (e) {
      AppLogger.warning('Delete account request to server failed: $e', tag: _tag);
    } finally {
      await _storage.clearCurrentUserData(forUser: _storage.currentUserEmail);
      AppLogger.info('Account deleted locally', tag: _tag);
    }
  }

  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
    required String newPasswordConfirm,
  }) async {
    await _apiClient.changePassword(
      oldPassword: oldPassword,
      newPassword: newPassword,
      newPasswordConfirm: newPasswordConfirm,
    );
  }

  Future<void> requestPasswordReset(String email) async {
    await _apiClient.requestPasswordReset(email.toLowerCase().trim());
  }

  Future<void> confirmPasswordReset({
    required String token,
    required String newPassword,
    required String newPasswordConfirm,
  }) async {
    await _apiClient.confirmPasswordReset(
      token: token,
      newPassword: newPassword,
      newPasswordConfirm: newPasswordConfirm,
    );
  }

  // ── Profile update ────────────────────────────────────────────────────

  Future<UserModel> updateProfile(UserModel current, {
    String? name,
    String? profilePicturePath,
    String? timeFormat,
    String? dateFormat,
    String? weekStartsOn,
    String? timezone,
    String? language,
  }) async {
    final updates = <String, dynamic>{};

    if (name != null && name.isNotEmpty) {
      updates[HiveKeys.userName] = name;
      updates[HiveKeys.userNameForEmail(current.email)] = name;
    }
    if (profilePicturePath != null) {
      updates[HiveKeys.profilePicturePath] = profilePicturePath;
      updates[HiveKeys.profilePicForEmail(current.email)] = profilePicturePath;
    }
    if (timeFormat != null) updates[HiveKeys.timeFormat] = timeFormat;
    if (dateFormat != null) updates[HiveKeys.dateFormat] = dateFormat;
    if (weekStartsOn != null) updates[HiveKeys.weekStartsOn] = weekStartsOn;
    if (timezone != null) updates[HiveKeys.timezone] = timezone;
    if (language != null) updates[HiveKeys.language] = language;

    if (updates.isNotEmpty) await _storage.writeAll(updates);

    final updatedModel = current.copyWith(
      name: name,
      profilePicturePath: profilePicturePath,
      timeFormat: timeFormat,
      dateFormat: dateFormat,
      weekStartsOn: weekStartsOn,
      timezone: timezone,
      language: language,
    );

    // Sync with Django if online
    var finalAvatarPath = updatedModel.profilePicturePath;
    if (profilePicturePath != null &&
        profilePicturePath.isNotEmpty &&
        !profilePicturePath.startsWith('http')) {
      try {
        final uploadedUrl = await _apiClient.uploadProfilePicture(profilePicturePath);
        if (uploadedUrl != null && uploadedUrl.isNotEmpty) {
          AppLogger.info('Profile picture uploaded to Django backend', tag: _tag);
          // Keep local path if present, or store remote URL when local isn't needed
          finalAvatarPath = profilePicturePath;
        }
      } catch (e) {
        AppLogger.warning('Failed to upload profile picture to Django backend: $e', tag: _tag);
      }
    }

    try {
      final syncData = <String, dynamic>{};
      if (name != null && name.isNotEmpty) syncData['name'] = name;
      if (timeFormat != null) syncData['time_format'] = timeFormat;
      if (dateFormat != null) syncData['date_format'] = dateFormat;
      if (weekStartsOn != null) syncData['week_starts_on'] = weekStartsOn;
      if (timezone != null) syncData['timezone'] = timezone;
      if (language != null) syncData['language'] = language;

      if (syncData.isNotEmpty) {
        await _apiClient.updateProfile(syncData);
        AppLogger.info('Profile synced to Django backend', tag: _tag);
      }
    } catch (e) {
      AppLogger.warning('Failed to sync profile changes to Django backend: $e', tag: _tag);
    }

    return updatedModel.copyWith(profilePicturePath: finalAvatarPath);
  }

  // ── Helpers ───────────────────────────────────────────────────────────

  Future<void> _persistSession(UserModel user) async {
    await _storage.writeAll({
      HiveKeys.isAuthenticated: true,
      HiveKeys.userName: user.name,
      HiveKeys.userEmail: user.email,
      HiveKeys.timeFormat: user.timeFormat,
      HiveKeys.dateFormat: user.dateFormat,
      HiveKeys.weekStartsOn: user.weekStartsOn,
      HiveKeys.timezone: user.timezone,
      HiveKeys.language: user.language,
    });
    if (user.profilePicturePath != null) {
      await _storage.write(HiveKeys.profilePicturePath, user.profilePicturePath);
    }
  }

  /// Maps ISO language codes from the backend (e.g. 'en') to display names.
  String _normalizeLanguage(String lang) {
    const codeMap = {
      'en': 'English',
      'es': 'Spanish',
      'fr': 'French',
      'de': 'German',
      'hi': 'Hindi',
      'ar': 'Arabic',
    };
    return codeMap[lang.toLowerCase()] ?? lang;
  }
}
