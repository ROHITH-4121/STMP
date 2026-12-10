import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../repositories/user_repository.dart';

/// Authentication and User State Provider.
///
/// Keeps UI reactive while delegating persistence and auth operations to [UserRepository].
class AuthProvider extends ChangeNotifier {
  final UserRepository _userRepository = UserRepository();

  UserModel _currentUser = UserModel.empty;

  bool get isAuthenticated => _currentUser.isAuthenticated;
  String? get userName => _currentUser.name.isEmpty ? null : _currentUser.name;
  String? get userEmail => _currentUser.email.isEmpty ? null : _currentUser.email;
  String? get profilePicturePath => _currentUser.profilePicturePath;
  String get timeFormat => _currentUser.timeFormat;
  String get dateFormat => _currentUser.dateFormat;
  String get weekStartsOn => _currentUser.weekStartsOn;
  String get timezone => _currentUser.timezone;
  String get language => _currentUser.language;

  UserModel get currentUser => _currentUser;

  /// Returns initials for the avatar when no profile picture is set
  String get initials => _currentUser.initials;

  AuthProvider() {
    _loadAuthState();
  }

  void _loadAuthState() {
    final user = _userRepository.loadCurrentUser();
    if (user != null) {
      _currentUser = user;
    } else {
      _currentUser = UserModel.empty;
    }
    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    try {
      _currentUser = await _userRepository.login(email, password);
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> signup(String name, String email, String password) async {
    try {
      _currentUser = await _userRepository.signup(name, email, password);
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> updateProfile({
    String? name,
    String? profilePicturePath,
    String? timeFormat,
    String? dateFormat,
    String? weekStartsOn,
    String? timezone,
    String? language,
  }) async {
    _currentUser = await _userRepository.updateProfile(
      _currentUser,
      name: name,
      profilePicturePath: profilePicturePath,
      timeFormat: timeFormat,
      dateFormat: dateFormat,
      weekStartsOn: weekStartsOn,
      timezone: timezone,
      language: language,
    );
    notifyListeners();
  }

  Future<void> logout() async {
    await _userRepository.logout();
    _currentUser = UserModel.empty;
    notifyListeners();
  }

  Future<void> deleteAccount() async {
    await _userRepository.deleteAccount();
    _currentUser = UserModel.empty;
    notifyListeners();
  }

  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
    required String newPasswordConfirm,
  }) async {
    await _userRepository.changePassword(
      oldPassword: oldPassword,
      newPassword: newPassword,
      newPasswordConfirm: newPasswordConfirm,
    );
  }

  Future<void> requestPasswordReset(String email) async {
    await _userRepository.requestPasswordReset(email);
  }
}
