import '../core/errors/app_exception.dart';

/// API-specific exception types.
///
/// Thrown by [ApiClient] when a network request fails.
/// The [statusCode] maps directly to HTTP response status codes.
class ApiException extends NetworkException {
  final Map<String, dynamic>? responseBody;

  const ApiException(
    super.message, {
    super.statusCode,
    this.responseBody,
    super.code = 'API_ERROR',
    super.cause,
  });

  // ── Common factory constructors ───────────────────────────────────────

  factory ApiException.unauthorized({String message = 'Unauthorized. Please log in again.'}) =>
      ApiException(message, statusCode: 401, code: 'UNAUTHORIZED');

  factory ApiException.forbidden({String message = 'Access denied.'}) =>
      ApiException(message, statusCode: 403, code: 'FORBIDDEN');

  factory ApiException.notFound({String message = 'Resource not found.'}) =>
      ApiException(message, statusCode: 404, code: 'NOT_FOUND');

  factory ApiException.serverError({String message = 'Server error. Please try again later.'}) =>
      ApiException(message, statusCode: 500, code: 'SERVER_ERROR');

  factory ApiException.timeout({String message = 'Request timed out.'}) =>
      ApiException(message, code: 'TIMEOUT');

  factory ApiException.noConnection({String message = 'No internet connection.'}) =>
      ApiException(message, code: 'NO_CONNECTION');

  factory ApiException.fromStatusCode(int statusCode, {Map<String, dynamic>? body}) {
    final serverMsg = _extractMessage(body);
    switch (statusCode) {
      case 400:
        return ApiException(serverMsg ?? 'Bad request.', statusCode: statusCode, responseBody: body, code: 'BAD_REQUEST');
      case 401:
        return ApiException.unauthorized(message: serverMsg ?? 'Unauthorized. Please log in again.');
      case 403:
        return ApiException.forbidden(message: serverMsg ?? 'Access denied.');
      case 404:
        return ApiException.notFound(message: serverMsg ?? 'Resource not found.');
      case 422:
        return ApiException(serverMsg ?? 'Validation error.', statusCode: statusCode, responseBody: body, code: 'VALIDATION_ERROR');
      case 429:
        return ApiException(serverMsg ?? 'Too many requests. Please wait.', statusCode: statusCode, code: 'RATE_LIMITED');
      default:
        return ApiException.serverError(message: serverMsg ?? 'Server error. Please try again later.');
    }
  }

  static String? _extractMessage(Map<String, dynamic>? body) {
    if (body == null) return null;
    final error = body['error'];
    if (error is Map && error['message'] != null) {
      return error['message'].toString();
    }
    if (body['message'] != null) return body['message'].toString();
    if (body['detail'] != null) return body['detail'].toString();
    return null;
  }

  @override
  String toString() => 'ApiException[$code] HTTP $statusCode: $message';
}
