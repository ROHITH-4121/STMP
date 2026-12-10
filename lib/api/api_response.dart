/// Generic API response wrapper for Django REST API calls.
///
/// Encapsulates status code, success flag, message, payload data, and errors.
class ApiResponse<T> {
  final bool isSuccess;
  final int statusCode;
  final String? message;
  final T? data;
  final Map<String, dynamic>? errors;

  const ApiResponse({
    required this.isSuccess,
    required this.statusCode,
    this.message,
    this.data,
    this.errors,
  });

  /// Factory for successful responses.
  factory ApiResponse.success(T data, {int statusCode = 200, String? message}) {
    return ApiResponse(
      isSuccess: true,
      statusCode: statusCode,
      message: message ?? 'Success',
      data: data,
    );
  }

  /// Factory for failure responses.
  factory ApiResponse.failure(String message, {int statusCode = 400, Map<String, dynamic>? errors}) {
    return ApiResponse(
      isSuccess: false,
      statusCode: statusCode,
      message: message,
      errors: errors,
    );
  }

  Map<String, dynamic> toJson(Object? Function(T value)? toJsonT) {
    final d = data;
    return {
      'isSuccess': isSuccess,
      'statusCode': statusCode,
      'message': message,
      'data': d != null && toJsonT != null ? toJsonT(d) : d,
      'errors': errors,
    };
  }

  factory ApiResponse.fromJson(
    Map<String, dynamic> json,
    T Function(dynamic json)? fromJsonT,
  ) {
    return ApiResponse(
      isSuccess: json['isSuccess'] as bool? ?? (json['statusCode'] as int? ?? 200) < 400,
      statusCode: json['statusCode'] as int? ?? 200,
      message: json['message'] as String?,
      data: json['data'] != null && fromJsonT != null ? fromJsonT(json['data']) : json['data'] as T?,
      errors: json['errors'] as Map<String, dynamic>?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ApiResponse<T> &&
          runtimeType == other.runtimeType &&
          isSuccess == other.isSuccess &&
          statusCode == other.statusCode &&
          message == other.message &&
          data == other.data;

  @override
  int get hashCode =>
      isSuccess.hashCode ^ statusCode.hashCode ^ message.hashCode ^ data.hashCode;
}
