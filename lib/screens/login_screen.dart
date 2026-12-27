import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'google_sign_in_web_button_stub.dart'
    if (dart.library.html) 'package:google_sign_in_web/web_only.dart'
    as google_sign_in_web;
import '../core/config/app_config.dart';
import '../core/errors/app_exception.dart';
import '../providers/auth_provider.dart';
import 'signup_screen.dart';
import 'main_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _isPasswordVisible = false;
  String? _errorMessage;
  static final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  late final Future<void> _googleInitialization;
  StreamSubscription<GoogleSignInAuthenticationEvent>? _googleAuthSubscription;

  @override
  void initState() {
    super.initState();
    _googleInitialization = _googleSignIn.initialize(
      clientId: kIsWeb ? AppConfig.googleServerClientId : null,
      serverClientId: kIsWeb ? null : AppConfig.googleServerClientId,
    );
    if (kIsWeb) {
      _googleInitialization.then<void>((_) {
        if (!mounted) return;
        _googleAuthSubscription = _googleSignIn.authenticationEvents.listen(
          _handleGoogleAuthenticationEvent,
          onError: _handleGoogleAuthenticationError,
        );
      }).catchError(_handleGoogleAuthenticationError);
    }
  }

  @override
  void dispose() {
    _googleAuthSubscription?.cancel();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleLogin() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      try {
        final success = await authProvider.login(
          _emailController.text.trim(),
          _passwordController.text,
        );
        if (mounted) setState(() => _isLoading = false);
        if (!mounted) return;
        if (!success) {
          setState(() {
            _errorMessage = 'Incorrect email or password. Please try again.';
            _passwordController.clear();
          });
        } else {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const MainScreen()),
          );
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _isLoading = false;
            _errorMessage = e.toString().replaceFirst('Exception: ', '');
            _passwordController.clear();
          });
        }
      }
    }
  }

  Future<void> _handleGoogleLogin() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      await _googleInitialization;
      if (!_googleSignIn.supportsAuthenticate()) {
        throw Exception(
            'Use the Google sign-in button provided by Google on this platform.');
      }
      final account = await _googleSignIn.authenticate();
      await _completeGoogleSignIn(account);
    } on GoogleSignInException catch (e) {
      if (e.code != GoogleSignInExceptionCode.canceled && mounted) {
        setState(() => _errorMessage =
            'Google sign-in failed: ${e.description ?? e.code.name}');
      }
    } catch (e) {
      if (mounted)
        setState(
            () => _errorMessage = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleGoogleAuthenticationEvent(
    GoogleSignInAuthenticationEvent event,
  ) async {
    if (event case GoogleSignInAuthenticationEventSignIn(:final user)) {
      await _completeGoogleSignIn(user);
    }
  }

  void _handleGoogleAuthenticationError(Object error) {
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _errorMessage = 'Google sign-in failed: ${error.toString()}';
    });
  }

  Future<void> _completeGoogleSignIn(GoogleSignInAccount account) async {
    if (mounted)
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    try {
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw Exception(
            'Google did not return an ID token. Check the OAuth client setup.');
      }
      if (!mounted) return;
      await Provider.of<AuthProvider>(context, listen: false)
          .loginWithGoogle(idToken);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const MainScreen()),
      );
    } catch (e) {
      if (mounted) {
        setState(
            () => _errorMessage = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.task_alt, size: 100, color: Colors.blueAccent),
                const SizedBox(height: 16),
                const Text(
                  'Smart Task Manager',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const Text(
                  'Sign in to manage your productivity',
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 32),
                // Error banner
                if (_errorMessage != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                      border:
                          Border.all(color: Colors.red.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline,
                            color: Colors.red, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(_errorMessage!,
                              style: const TextStyle(
                                  color: Colors.red, fontSize: 13)),
                        ),
                      ],
                    ),
                  ),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  validator: (value) =>
                      value!.isEmpty ? 'Enter your email' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _passwordController,
                  obscureText: !_isPasswordVisible,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _isPasswordVisible
                            ? Icons.visibility
                            : Icons.visibility_off,
                      ),
                      onPressed: () {
                        setState(
                            () => _isPasswordVisible = !_isPasswordVisible);
                      },
                    ),
                  ),
                  validator: (value) =>
                      value!.length < 6 ? 'Password too short' : null,
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _showForgotPasswordDialog,
                    child: const Text('Forgot Password?'),
                  ),
                ),
                const SizedBox(height: 16),
                Semantics(
                  identifier: 'login_submit',
                  button: true,
                  child: SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _handleLogin,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueAccent,
                        foregroundColor: Colors.white,
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2),
                            )
                          : const Text('LOGIN'),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text("Don't have an account?"),
                    Semantics(
                      identifier: 'login_signup',
                      button: true,
                      child: TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (context) => const SignupScreen()),
                          );
                        },
                        child: const Text('Sign Up',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const Row(
                  children: [
                    Expanded(child: Divider()),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: Text('OR', style: TextStyle(color: Colors.grey)),
                    ),
                    Expanded(child: Divider()),
                  ],
                ),
                const SizedBox(height: 24),
                if (kIsWeb)
                  SizedBox(
                    width: 240,
                    height: 44,
                    child: google_sign_in_web.renderButton(),
                  )
                else
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _socialButton(Icons.g_mobiledata, _handleGoogleLogin),
                      const SizedBox(width: 20),
                      _socialButton(Icons.apple, _showSocialUnavailable),
                      const SizedBox(width: 20),
                      _socialButton(Icons.facebook, _showSocialUnavailable),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showSocialUnavailable() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
            'Social sign-in is not configured yet. Please sign in with email and password.'),
      ),
    );
  }

  Future<void> _showForgotPasswordDialog() async {
    final resetEmailCtrl =
        TextEditingController(text: _emailController.text.trim());
    final resetTokenCtrl = TextEditingController();
    final newPasswordCtrl = TextEditingController();
    final confirmPasswordCtrl = TextEditingController();
    final resetFormKey = GlobalKey<FormState>();
    bool sending = false;
    bool resetRequested = false;
    String? dialogError;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Reset Password'),
          content: SingleChildScrollView(
            child: Form(
              key: resetFormKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (dialogError != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(dialogError!,
                          style:
                              const TextStyle(color: Colors.red, fontSize: 12)),
                    ),
                  TextFormField(
                    controller: resetEmailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    readOnly: resetRequested,
                    decoration: const InputDecoration(
                      labelText: 'Account Email',
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                    validator: (v) => (v == null || !v.contains('@'))
                        ? 'Enter a valid email'
                        : null,
                  ),
                  if (resetRequested) ...[
                    const SizedBox(height: 12),
                    const Text(
                      'Enter the 6-digit code sent to your registered email. Check Spam/Junk too. The code expires in 10 minutes.',
                      style: TextStyle(fontSize: 12),
                    ),
                    TextFormField(
                      controller: resetTokenCtrl,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: '6-digit email code',
                        counterText: '',
                      ),
                      validator: (v) =>
                          v == null || !RegExp(r'^\d{6}$').hasMatch(v.trim())
                              ? 'Enter the 6-digit code from your email'
                              : null,
                    ),
                    TextFormField(
                      controller: newPasswordCtrl,
                      obscureText: true,
                      decoration:
                          const InputDecoration(labelText: 'New password'),
                      validator: (v) => (v == null || v.length < 8)
                          ? 'Use at least 8 characters'
                          : null,
                    ),
                    TextFormField(
                      controller: confirmPasswordCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(
                          labelText: 'Confirm new password'),
                      validator: (v) => v != newPasswordCtrl.text
                          ? 'Passwords do not match'
                          : null,
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: sending ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: sending
                  ? null
                  : () async {
                      if (!resetFormKey.currentState!.validate()) return;
                      setDialogState(() {
                        sending = true;
                        dialogError = null;
                      });
                      try {
                        final auth =
                            Provider.of<AuthProvider>(context, listen: false);
                        if (!resetRequested) {
                          await auth
                              .requestPasswordReset(resetEmailCtrl.text.trim());
                          setDialogState(() {
                            sending = false;
                            resetRequested = true;
                          });
                        } else {
                          await auth.confirmPasswordReset(
                            token: resetTokenCtrl.text,
                            newPassword: newPasswordCtrl.text,
                            newPasswordConfirm: confirmPasswordCtrl.text,
                          );
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                    'Password reset. Sign in with your new password.'),
                              ),
                            );
                          }
                        }
                      } catch (e) {
                        setDialogState(() {
                          sending = false;
                          dialogError = e is AppException
                              ? e.message
                              : e.toString().replaceFirst('Exception: ', '');
                        });
                      }
                    },
              child: sending
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(resetRequested ? 'Verify & Set Password' : 'Send OTP'),
            ),
          ],
        ),
      ),
    );
    resetEmailCtrl.dispose();
    resetTokenCtrl.dispose();
    newPasswordCtrl.dispose();
    confirmPasswordCtrl.dispose();
  }

  Widget _socialButton(IconData icon, VoidCallback onPressed) {
    return InkWell(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Icon(icon, size: 30),
      ),
    );
  }
}
