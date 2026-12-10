/// User profile model.
///
/// Designed to map cleanly to the Django User model for future REST API
/// integration.  All fields use JSON-serializable types.
class UserModel {
  final String id;
  final String name;
  final String email;
  final String? profilePicturePath;
  final String timeFormat;
  final String dateFormat;
  final String weekStartsOn;
  final String timezone;
  final String language;
  final DateTime? createdAt;
  final bool isAuthenticated;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.profilePicturePath,
    this.timeFormat = '12',
    this.dateFormat = 'MM/dd/yyyy',
    this.weekStartsOn = 'Monday',
    this.timezone = 'Asia/Kolkata',
    this.language = 'English',
    this.createdAt,
    this.isAuthenticated = false,
  });

  // ── JSON serialization ────────────────────────────────────────────────

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'profilePicturePath': profilePicturePath,
        'timeFormat': timeFormat,
        'dateFormat': dateFormat,
        'weekStartsOn': weekStartsOn,
        'timezone': timezone,
        'language': language,
        'createdAt': createdAt?.toIso8601String(),
        'isAuthenticated': isAuthenticated,
      };

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        email: json['email'] as String? ?? '',
        profilePicturePath: json['profilePicturePath'] as String?,
        timeFormat: json['timeFormat'] as String? ?? '12',
        dateFormat: json['dateFormat'] as String? ?? 'MM/dd/yyyy',
        weekStartsOn: json['weekStartsOn'] as String? ?? 'Monday',
        timezone: json['timezone'] as String? ?? 'Asia/Kolkata',
        language: json['language'] as String? ?? 'English',
        createdAt: json['createdAt'] != null
            ? DateTime.tryParse(json['createdAt'] as String)
            : null,
        isAuthenticated: json['isAuthenticated'] as bool? ?? false,
      );

  /// Returns initials derived from [name] (max 2 characters).
  String get initials {
    if (name.trim().isEmpty) return 'U';
    final parts = name.trim().split(' ').where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return parts[0][0].toUpperCase();
  }

  /// Returns a copy of this [UserModel] with the given fields replaced.
  UserModel copyWith({
    String? id,
    String? name,
    String? email,
    String? profilePicturePath,
    String? timeFormat,
    String? dateFormat,
    String? weekStartsOn,
    String? timezone,
    String? language,
    DateTime? createdAt,
    bool? isAuthenticated,
  }) =>
      UserModel(
        id: id ?? this.id,
        name: name ?? this.name,
        email: email ?? this.email,
        profilePicturePath: profilePicturePath ?? this.profilePicturePath,
        timeFormat: timeFormat ?? this.timeFormat,
        dateFormat: dateFormat ?? this.dateFormat,
        weekStartsOn: weekStartsOn ?? this.weekStartsOn,
        timezone: timezone ?? this.timezone,
        language: language ?? this.language,
        createdAt: createdAt ?? this.createdAt,
        isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      );

  /// An empty / unauthenticated user.
  static const UserModel empty = UserModel(id: '', name: '', email: '');

  @override
  String toString() => 'UserModel(id: $id, email: $email)';
}
