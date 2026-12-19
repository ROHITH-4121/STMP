import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/config/app_config.dart';
import '../core/errors/logger.dart';
import 'api_endpoints.dart';
import 'api_exception.dart';
import 'auth_interceptor.dart';
import 'network_manager.dart';
import 'response_parser.dart';

/// HTTP client for the Django REST API.
///
/// Handles real network connectivity, custom headers with JWT authentication,
/// and automatic token refreshing on 401 Unauthorized errors.
class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;
  ApiClient._internal();

  static const String _tag = 'ApiClient';

  final NetworkManager _networkManager = NetworkManager();
  final AuthInterceptor _authInterceptor = AuthInterceptor();

  // Helper method to execute requests with error handling and automatic JWT refresh
  Future<dynamic> _sendRequest(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool isRetry = false,
  }) async {
    await _networkManager.requireConnection();

    final urlStr = ApiEndpoints.url(path);
    final uri = Uri.parse(urlStr);
    final headers = _authInterceptor.getHeaders();
    final bodyStr = body != null ? jsonEncode(body) : null;

    AppLogger.info('[$method] $urlStr', tag: _tag);
    if (bodyStr != null && !path.startsWith('/auth/')) {
      AppLogger.debug('Request Body: $bodyStr', tag: _tag);
    }

    http.Response response;
    try {
      if (method == 'GET') {
        response = await http.get(uri, headers: headers).timeout(
              const Duration(milliseconds: AppConfig.receiveTimeoutMs),
            );
      } else if (method == 'POST') {
        response =
            await http.post(uri, headers: headers, body: bodyStr).timeout(
                  const Duration(milliseconds: AppConfig.receiveTimeoutMs),
                );
      } else if (method == 'PUT') {
        response = await http.put(uri, headers: headers, body: bodyStr).timeout(
              const Duration(milliseconds: AppConfig.receiveTimeoutMs),
            );
      } else if (method == 'PATCH') {
        response =
            await http.patch(uri, headers: headers, body: bodyStr).timeout(
                  const Duration(milliseconds: AppConfig.receiveTimeoutMs),
                );
      } else if (method == 'DELETE') {
        response = await http.delete(uri, headers: headers).timeout(
              const Duration(milliseconds: AppConfig.receiveTimeoutMs),
            );
      } else {
        throw ApiException('Unsupported HTTP method: $method',
            code: 'UNSUPPORTED_METHOD');
      }
    } catch (e) {
      AppLogger.error('HTTP request failed: $method $urlStr',
          exception: e, tag: _tag);
      throw ApiException('Network request failed: $e',
          cause: e, code: 'NETWORK_FAILURE');
    }

    AppLogger.info('Response Code: ${response.statusCode}', tag: _tag);
    AppLogger.debug('Response Body: ${response.body}', tag: _tag);

    // Decode response body if present
    dynamic parsedBody;
    if (response.body.isNotEmpty) {
      try {
        parsedBody = jsonDecode(response.body);
      } catch (e) {
        AppLogger.warning('Failed to parse response body as JSON', tag: _tag);
      }
    }

    // Handle token refresh on 401 Unauthorized
    if (response.statusCode == 401 && !isRetry) {
      final refresh = _authInterceptor.refreshToken;
      if (refresh != null && refresh.isNotEmpty) {
        AppLogger.info('Attempting token refresh...', tag: _tag);
        final refreshSucceeded = await _tryTokenRefresh(refresh);
        if (refreshSucceeded) {
          AppLogger.info(
              'Token refresh succeeded. Retrying original request...',
              tag: _tag);
          return _sendRequest(method, path, body: body, isRetry: true);
        }
      }
    }

    ResponseParser.ensureSuccess(response.statusCode,
        body: parsedBody is Map<String, dynamic> ? parsedBody : null);
    return parsedBody;
  }

  // Attempt to refresh the JWT token using the refresh endpoint
  Future<bool> _tryTokenRefresh(String refresh) async {
    try {
      final urlStr = ApiEndpoints.url(ApiEndpoints.refreshToken);
      final uri = Uri.parse(urlStr);
      final response = await http
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json'
            },
            body: jsonEncode({'refresh': refresh}),
          )
          .timeout(const Duration(milliseconds: AppConfig.connectTimeoutMs));

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        final String? newAccess =
            data['data']?['tokens']?['access'] ?? data['access'];
        final String? newRefresh =
            data['data']?['tokens']?['refresh'] ?? data['refresh'] ?? refresh;
        if (newAccess != null) {
          await _authInterceptor.setTokens(newAccess, newRefresh ?? refresh);
          return true;
        }
      }
    } catch (e) {
      AppLogger.warning('Token refresh failed with exception: $e', tag: _tag);
    }
    AppLogger.warning('Token refresh failed. Logging user out...', tag: _tag);
    await _authInterceptor.clearTokens();
    return false;
  }

  // ── Auth ──────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> login(String email, String password) async {
    final response = await _sendRequest('POST', ApiEndpoints.login, body: {
      'email': email,
      'password': password,
    });

    final Map<String, dynamic> data = ResponseParser.parseJsonObject(response);
    final String? access = data['data']?['tokens']?['access'];
    final String? refresh = data['data']?['tokens']?['refresh'];
    if (access != null && refresh != null) {
      await _authInterceptor.setTokens(access, refresh);
    }

    return {
      'token': access,
      'user': data['data']?['user'] ?? {},
    };
  }

  Future<Map<String, dynamic>> loginWithGoogle(String idToken) async {
    final response = await _sendRequest('POST', ApiEndpoints.googleLogin,
        body: {'id_token': idToken});
    final Map<String, dynamic> data = ResponseParser.parseJsonObject(response);
    final String? access = data['data']?['tokens']?['access'];
    final String? refresh = data['data']?['tokens']?['refresh'];
    if (access == null || refresh == null) {
      throw ApiException('Google sign-in did not return a valid session.',
          code: 'INVALID_AUTH_RESPONSE');
    }
    await _authInterceptor.setTokens(access, refresh);
    return {'token': access, 'user': data['data']?['user'] ?? {}};
  }

  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final response = await _sendRequest('POST', ApiEndpoints.register, body: {
      'name': name,
      'email': email,
      'password': password,
      'password_confirm': password, // Django RegisterSerializer validation
    });

    final Map<String, dynamic> data = ResponseParser.parseJsonObject(response);
    final String? access = data['data']?['tokens']?['access'];
    final String? refresh = data['data']?['tokens']?['refresh'];
    if (access != null && refresh != null) {
      await _authInterceptor.setTokens(access, refresh);
    }

    return {
      'token': access,
      'user': data['data']?['user'] ?? {},
    };
  }

  Future<void> logout() async {
    final refresh = _authInterceptor.refreshToken;
    try {
      if (refresh != null && refresh.isNotEmpty) {
        await _sendRequest('POST', ApiEndpoints.logout, body: {
          'refresh': refresh,
        });
      }
    } finally {
      await _authInterceptor.clearTokens();
    }
  }

  Future<void> deleteAccount() async {
    await _sendRequest('DELETE', ApiEndpoints.deleteAccount);
  }

  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
    required String newPasswordConfirm,
  }) async {
    await _sendRequest('POST', ApiEndpoints.changePassword, body: {
      'old_password': oldPassword,
      'new_password': newPassword,
      'new_password_confirm': newPasswordConfirm,
    });
  }

  Future<void> requestPasswordReset(String email) async {
    await _sendRequest('POST', ApiEndpoints.forgotPassword, body: {
      'email': email,
    });
  }

  Future<void> confirmPasswordReset({
    required String token,
    required String newPassword,
    required String newPasswordConfirm,
  }) async {
    await _sendRequest('POST', ApiEndpoints.confirmPasswordReset, body: {
      'token': token.trim(),
      'new_password': newPassword,
      'new_password_confirm': newPasswordConfirm,
    });
  }

  // ── Tasks & Categories ────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getTasks() async {
    final tasks = <Map<String, dynamic>>[];
    final baseUri = Uri.parse(AppConfig.apiBaseUrl);
    var requestPath = ApiEndpoints.tasks;
    var pageCount = 0;

    while (true) {
      final response = await _sendRequest('GET', requestPath);
      if (response is! Map) {
        tasks.addAll(ResponseParser.parseJsonList(response));
        return tasks;
      }

      // Handle the standard API envelope as well as Django REST Framework's
      // paginated shape ({count, next, previous, results}).
      final data = response['data'];
      if (data is List) {
        tasks.addAll(ResponseParser.parseJsonList(data));
        return tasks;
      }
      final results = response['results'];
      if (results is! List) {
        tasks.addAll(ResponseParser.parseJsonList(response));
        return tasks;
      }
      tasks.addAll(ResponseParser.parseJsonList(results));

      final next = response['next']?.toString();
      if (next == null || next.isEmpty) return tasks;
      if (++pageCount >= 100) {
        throw ApiException(
          'Task list pagination exceeded the 100-page safety limit.',
          code: 'PAGINATION_LIMIT',
        );
      }

      final nextUri = baseUri.resolve(next);
      if (nextUri.scheme != baseUri.scheme ||
          nextUri.host != baseUri.host ||
          nextUri.port != baseUri.port) {
        throw ApiException(
          'The task API returned a pagination link to a different server.',
          code: 'INVALID_PAGINATION_LINK',
        );
      }
      var relativePath = nextUri.path;
      final basePath = baseUri.path.replaceFirst(RegExp(r'/+$'), '');
      if (basePath.isNotEmpty && relativePath.startsWith('$basePath/')) {
        relativePath = relativePath.substring(basePath.length);
      }
      requestPath =
          '$relativePath${nextUri.hasQuery ? '?${nextUri.query}' : ''}';
    }
  }

  Future<Map<String, dynamic>> createTask(Map<String, dynamic> taskJson) async {
    final response =
        await _sendRequest('POST', ApiEndpoints.tasks, body: taskJson);
    final data = ResponseParser.parseJsonObject(response);
    return data['data'] ?? data;
  }

  Future<Map<String, dynamic>> updateTask(
      String id, Map<String, dynamic> taskJson) async {
    final response = await _sendRequest('PATCH', ApiEndpoints.taskDetail(id),
        body: taskJson);
    final data = ResponseParser.parseJsonObject(response);
    return data['data'] ?? data;
  }

  Future<void> deleteTask(String id) async {
    await _sendRequest('DELETE', ApiEndpoints.taskDetail(id));
  }

  Future<List<Map<String, dynamic>>> bulkSyncTasks(
      List<Map<String, dynamic>> tasksList) async {
    final response = await _sendRequest('POST', ApiEndpoints.tasksBulk, body: {
      'tasks': tasksList,
    });
    final Map<String, dynamic> data = ResponseParser.parseJsonObject(response);
    return ResponseParser.parseJsonList(data['data']);
  }

  Future<void> bulkDeleteTasks(List<String> ids) async {
    await _sendRequest('DELETE', ApiEndpoints.tasksBulk, body: {
      'ids': ids,
    });
  }

  // ── Categories ────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getCategories() async {
    final response = await _sendRequest('GET', '/categories/');
    if (response is Map && response.containsKey('data')) {
      return ResponseParser.parseJsonList(response['data']);
    }
    return ResponseParser.parseJsonList(response);
  }

  Future<Map<String, dynamic>> createCategory(
      Map<String, dynamic> categoryJson) async {
    final response =
        await _sendRequest('POST', '/categories/', body: categoryJson);
    final data = ResponseParser.parseJsonObject(response);
    return data['data'] ?? data;
  }

  Future<void> deleteCategory(String id) async {
    await _sendRequest('DELETE', '/categories/$id/');
  }

  // ── Planner & Habits ──────────────────────────────────────────────────

  Future<Map<String, dynamic>> getPlannerSettings() async {
    final response = await _sendRequest('GET', ApiEndpoints.plannerSettings);
    final data = ResponseParser.parseJsonObject(response);
    return data['data'] ?? data;
  }

  Future<Map<String, dynamic>> updatePlannerSettings(
      Map<String, dynamic> settingsJson) async {
    final response = await _sendRequest('PATCH', ApiEndpoints.plannerSettings,
        body: settingsJson);
    final data = ResponseParser.parseJsonObject(response);
    return data['data'] ?? data;
  }

  Future<Map<String, dynamic>> generateSchedule(
      Map<String, dynamic> settingsJson) async {
    final response = await _sendRequest('POST', ApiEndpoints.generateSchedule,
        body: settingsJson);
    final data = ResponseParser.parseJsonObject(response);
    return data;
  }

  Future<Map<String, dynamic>> regenerateSchedule({String? date}) async {
    final body = date != null ? {'date': date} : <String, dynamic>{};
    final response =
        await _sendRequest('POST', ApiEndpoints.regenerateSchedule, body: body);
    final data = ResponseParser.parseJsonObject(response);
    return data;
  }

  Future<Map<String, dynamic>> getAIInsights() async {
    final response = await _sendRequest('GET', ApiEndpoints.plannerInsights);
    final data = ResponseParser.parseJsonObject(response);
    return data['data'] ?? data;
  }

  Future<void> updateInsightScore(
      int productivityScore, int tasksCompleted) async {
    await _sendRequest('PATCH', ApiEndpoints.plannerInsights, body: {
      'productivityScore': productivityScore,
      'tasksCompleted': tasksCompleted,
    });
  }

  Future<List<Map<String, dynamic>>> getSchedule() async {
    final response = await _sendRequest('GET', ApiEndpoints.schedule);
    if (response is Map && response.containsKey('data')) {
      return ResponseParser.parseJsonList(response['data']);
    }
    return ResponseParser.parseJsonList(response);
  }

  Future<Map<String, dynamic>> updateScheduleEntry(
      String id, Map<String, dynamic> entryJson) async {
    final response = await _sendRequest('PATCH', ApiEndpoints.scheduleEntry(id),
        body: entryJson);
    final data = ResponseParser.parseJsonObject(response);
    return data['data'] ?? data;
  }

  // ── Habits ────────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getHabits() async {
    final response = await _sendRequest('GET', '/habits/');
    if (response is Map && response.containsKey('data')) {
      return ResponseParser.parseJsonList(response['data']);
    }
    return ResponseParser.parseJsonList(response);
  }

  Future<Map<String, dynamic>> createHabit(
      Map<String, dynamic> habitJson) async {
    final response = await _sendRequest('POST', '/habits/', body: habitJson);
    final data = ResponseParser.parseJsonObject(response);
    return data['data'] ?? data;
  }

  Future<Map<String, dynamic>> updateHabit(
      String id, Map<String, dynamic> habitJson) async {
    final response =
        await _sendRequest('PATCH', '/habits/$id/', body: habitJson);
    final data = ResponseParser.parseJsonObject(response);
    return data['data'] ?? data;
  }

  Future<void> deleteHabit(String id) async {
    await _sendRequest('DELETE', '/habits/$id/');
  }

  // ── Profile & App Settings ───────────────────────────────────────────

  Future<Map<String, dynamic>> getProfile() async {
    final response = await _sendRequest('GET', ApiEndpoints.profile);
    final data = ResponseParser.parseJsonObject(response);
    return data['data'] ?? data;
  }

  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> data) async {
    final response =
        await _sendRequest('PATCH', ApiEndpoints.profile, body: data);
    final responseData = ResponseParser.parseJsonObject(response);
    return responseData['data'] ?? responseData;
  }

  Future<String?> uploadProfilePicture(String filePath) async {
    await _networkManager.requireConnection();
    final urlStr = ApiEndpoints.url(ApiEndpoints.profilePicture);
    final uri = Uri.parse(urlStr);

    final request = http.MultipartRequest('POST', uri);
    final headers = _authInterceptor.getHeaders();
    headers.remove('Content-Type');
    request.headers.addAll(headers);
    request.files.add(await http.MultipartFile.fromPath('avatar', filePath));

    http.StreamedResponse streamed;
    try {
      streamed = await request.send().timeout(
            const Duration(milliseconds: AppConfig.receiveTimeoutMs),
          );
    } catch (e) {
      throw ApiException('Profile picture upload failed: $e',
          cause: e, code: 'NETWORK_FAILURE');
    }

    final response = await http.Response.fromStream(streamed);
    Map<String, dynamic>? parsedBody;
    if (response.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) parsedBody = decoded;
      } catch (_) {}
    }

    if (response.statusCode == 401) {
      final refresh = _authInterceptor.refreshToken;
      if (refresh != null &&
          refresh.isNotEmpty &&
          await _tryTokenRefresh(refresh)) {
        return uploadProfilePicture(filePath);
      }
    }

    ResponseParser.ensureSuccess(response.statusCode, body: parsedBody);
    final avatarUrl = parsedBody?['data']?['avatar_url']?.toString();
    if (avatarUrl != null && avatarUrl.startsWith('/')) {
      return uri.resolve(avatarUrl).toString();
    }
    return avatarUrl;
  }

  Future<Map<String, dynamic>> syncSettings(
      Map<String, dynamic> settings) async {
    final response =
        await _sendRequest('PATCH', ApiEndpoints.appSettings, body: settings);
    final data = ResponseParser.parseJsonObject(response);
    return data['data'] ?? data;
  }

  // ── Notifications ─────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getNotifications() async {
    final response = await _sendRequest('GET', ApiEndpoints.notifications);
    if (response is Map && response.containsKey('data')) {
      return ResponseParser.parseJsonList(response['data']);
    }
    return ResponseParser.parseJsonList(response);
  }

  Future<void> registerFcmToken(
      String token, String deviceId, String platform) async {
    await _sendRequest('POST', ApiEndpoints.fcmToken, body: {
      'token': token,
      'deviceId': deviceId,
      'platform': platform,
    });
  }

  // ── Statistics ────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> getTodayStats() async {
    final response = await _sendRequest('GET', ApiEndpoints.statsToday);
    final data = ResponseParser.parseJsonObject(response);
    return data['data'] ?? data;
  }

  Future<List<Map<String, dynamic>>> getWeeklyStats() async {
    final response = await _sendRequest('GET', ApiEndpoints.statsWeekly);
    if (response is Map && response.containsKey('data')) {
      return ResponseParser.parseJsonList(response['data']);
    }
    return ResponseParser.parseJsonList(response);
  }
}
