/// Base class for all application-specific exceptions.
///
/// Subclass [AppException] for domain-specific errors so that
/// repository and service layers can throw typed exceptions instead
/// of raw strings or generic [Exception]s.
class AppException implements Exception {
  final String message;
  final String? code;
  final Object? cause;

  const AppException(this.message, {this.code, this.cause});

  @override
  String toString() => 'AppException[$code]: $message';
}

/// Thrown when a local storage (Hive) operation fails.
class StorageException extends AppException {
  const StorageException(super.message, {super.code = 'STORAGE_ERROR', super.cause});
}

/// Thrown when an authentication operation fails.
class AuthException extends AppException {
  const AuthException(super.message, {super.code = 'AUTH_ERROR', super.cause});
}

/// Thrown when a task operation fails (create / update / delete).
class TaskException extends AppException {
  const TaskException(super.message, {super.code = 'TASK_ERROR', super.cause});
}

/// Thrown when settings persistence fails.
class SettingsException extends AppException {
  const SettingsException(super.message, {super.code = 'SETTINGS_ERROR', super.cause});
}

/// Thrown when a backup or restore operation fails.
class BackupException extends AppException {
  const BackupException(super.message, {super.code = 'BACKUP_ERROR', super.cause});
}

/// Thrown when a notification scheduling operation fails.
class NotificationException extends AppException {
  const NotificationException(super.message, {super.code = 'NOTIFICATION_ERROR', super.cause});
}

/// Thrown when an API / network operation fails.
class NetworkException extends AppException {
  final int? statusCode;

  const NetworkException(super.message, {
    this.statusCode,
    super.code = 'NETWORK_ERROR',
    super.cause,
  });
}

/// Represents a failure result that can be returned instead of throwing.
///
/// Useful when you want to surface an error to the UI without crashing.
class Failure {
  final String message;
  final String? code;

  const Failure(this.message, {this.code});

  /// Create a [Failure] from an [AppException].
  factory Failure.fromException(AppException e) =>
      Failure(e.message, code: e.code);

  /// A generic unknown failure.
  static const Failure unknown = Failure('An unexpected error occurred.', code: 'UNKNOWN');

  @override
  String toString() => 'Failure[$code]: $message';
}
