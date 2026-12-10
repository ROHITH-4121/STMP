import 'api_exception.dart';

/// Response parser for API responses.
///
/// Converts raw response maps / strings into typed models or handles HTTP
/// errors uniformly.
class ResponseParser {
  ResponseParser._();

  /// Parse a JSON object into a map, validating it is not null.
  static Map<String, dynamic> parseJsonObject(dynamic response) {
    if (response is Map<String, dynamic>) {
      return response;
    }
    throw const ApiException('Invalid JSON response format', code: 'PARSE_ERROR');
  }

  /// Parse a JSON list into a list of maps.
  static List<Map<String, dynamic>> parseJsonList(dynamic response) {
    if (response is List) {
      return response.map((item) => parseJsonObject(item)).toList();
    }
    throw const ApiException('Expected JSON array response', code: 'PARSE_ERROR');
  }

  /// Handle error status codes from HTTP responses.
  static void ensureSuccess(int statusCode, {Map<String, dynamic>? body}) {
    if (statusCode >= 200 && statusCode < 300) {
      return;
    }
    throw ApiException.fromStatusCode(statusCode, body: body);
  }
}
