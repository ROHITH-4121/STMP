/// String manipulation utilities used across the app.
class AppStringUtils {
  AppStringUtils._();

  /// Returns the initials for a display name (max 2 characters).
  ///
  /// Examples:
  ///   'John Doe'    → 'JD'
  ///   'Alice'       → 'A'
  ///   ''            → 'U'
  static String initials(String? name) {
    if (name == null || name.trim().isEmpty) return 'U';
    final parts = name.trim().split(' ').where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
    }
    return parts.first[0].toUpperCase();
  }

  /// Sanitises a string so it is safe to use as a Hive box name.
  ///
  /// Replaces all non-alphanumeric characters with underscores and
  /// lowercases the result.
  static String toHiveBoxName(String input) =>
      input.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_').toLowerCase();

  /// Capitalises the first letter of [s].
  static String capitalise(String s) =>
      s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';

  /// Truncates [s] to [maxLength] characters, appending '…' if truncated.
  static String truncate(String s, int maxLength) =>
      s.length <= maxLength ? s : '${s.substring(0, maxLength)}…';

  /// Returns true if [email] matches a basic e-mail format.
  static bool isValidEmail(String email) =>
      RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(email);

  /// Returns true if [password] meets the minimum strength requirement
  /// (at least 6 characters).
  static bool isValidPassword(String password) => password.length >= 6;
}
