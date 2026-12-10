import '../core/errors/logger.dart';
import '../services/storage_service.dart';

/// Authentication interceptor for attaching JWT tokens to API requests.
class AuthInterceptor {
  static final AuthInterceptor _instance = AuthInterceptor._internal();
  factory AuthInterceptor() => _instance;
  AuthInterceptor._internal();

  static const String _tag = 'AuthInterceptor';
  static const String _accessTokenKey = 'jwt_access_token';
  static const String _refreshTokenKey = 'jwt_refresh_token';

  final StorageService _storage = StorageService();

  String? get accessToken => _storage.read<String>(_accessTokenKey);
  String? get refreshToken => _storage.read<String>(_refreshTokenKey);

  Future<void> setTokens(String access, String refresh) async {
    await _storage.write(_accessTokenKey, access);
    await _storage.write(_refreshTokenKey, refresh);
    AppLogger.debug('JWT tokens updated in storage', tag: _tag);
  }

  Future<void> clearTokens() async {
    await _storage.delete(_accessTokenKey);
    await _storage.delete(_refreshTokenKey);
    AppLogger.debug('JWT tokens cleared from storage', tag: _tag);
  }

  /// Inject authorization header into HTTP headers map.
  Map<String, String> getHeaders([Map<String, String>? existingHeaders]) {
    final headers = existingHeaders ?? <String, String>{};
    headers['Content-Type'] = 'application/json';
    headers['Accept'] = 'application/json';

    final token = accessToken;
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }

    return headers;
  }
}
