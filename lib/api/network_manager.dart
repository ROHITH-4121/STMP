import 'package:connectivity_plus/connectivity_plus.dart';
import '../core/config/app_config.dart';
import '../core/errors/logger.dart';
import 'api_exception.dart';

/// Network manager — checks connectivity and enforces API configuration.
class NetworkManager {
  static final NetworkManager _instance = NetworkManager._internal();
  factory NetworkManager() => _instance;
  NetworkManager._internal();

  static const String _tag = 'NetworkManager';

  /// Returns true when the device has an active network connection.
  Future<bool> isConnected() async {
    try {
      final List<ConnectivityResult> connectivityResult = await Connectivity().checkConnectivity();
      return connectivityResult.any((result) => result != ConnectivityResult.none);
    } catch (e) {
      AppLogger.warning('Connectivity check failed: $e', tag: _tag);
      return false;
    }
  }

  /// Ensures the network is available before making a call.
  /// Throws an [ApiException] (subclass of [NetworkException]) if offline.
  Future<void> requireConnection() async {
    final connected = await isConnected();
    if (!connected) {
      AppLogger.warning('No network connection', tag: _tag);
      throw ApiException.noConnection(
        message: 'No internet connection. Please check your network settings.',
      );
    }
  }

  /// Logs the API base URL in use.
  void logConfig() {
    AppLogger.info('API base URL: ${AppConfig.apiBaseUrl}', tag: _tag);
    AppLogger.info('Mock mode: ${AppConfig.useMockApi}', tag: _tag);
  }
}
