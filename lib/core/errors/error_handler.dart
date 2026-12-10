import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'logger.dart';
import 'app_exception.dart';

/// Centralised error handling for the Smart Task Manager Pro app.
///
/// Provides helpers to:
/// - Log exceptions with context
/// - Show user-friendly snackbars / dialogs for errors
/// - Wrap async calls safely and return a [Failure] on error
class ErrorHandler {
  ErrorHandler._();

  // ── Logging ───────────────────────────────────────────────────────────

  /// Log an [AppException] with optional context.
  static void log(AppException e, {String? context}) {
    AppLogger.error(
      context != null ? '[$context] ${e.message}' : e.message,
      exception: e.cause,
      tag: e.code,
    );
  }

  /// Log any unhandled exception.
  static void logUnhandled(Object error, StackTrace stackTrace, {String? context}) {
    AppLogger.error(
      context != null ? '[$context] Unhandled: $error' : 'Unhandled: $error',
      exception: error,
      stackTrace: stackTrace,
    );
  }

  // ── UI Helpers ────────────────────────────────────────────────────────

  /// Show a floating snackbar with the error message.
  static void showSnackbar(BuildContext context, String message, {bool isError = true}) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.inter(color: Colors.white),
        ),
        backgroundColor: isError ? Colors.redAccent : Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  /// Show an error dialog.
  static Future<void> showDialog(
    BuildContext context, {
    required String title,
    required String message,
    String buttonLabel = 'OK',
  }) async {
    if (!context.mounted) return;
    return showAdaptiveDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title, style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
        content: Text(message, style: GoogleFonts.inter()),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(buttonLabel),
          ),
        ],
      ),
    );
  }

  // ── Safe Execution ────────────────────────────────────────────────────

  /// Executes [action] and returns a [Failure] on error, or null on success.
  ///
  /// Example:
  /// ```dart
  /// final failure = await ErrorHandler.guard(() => repository.saveTask(task));
  /// if (failure != null) ErrorHandler.showSnackbar(context, failure.message);
  /// ```
  static Future<Failure?> guard(Future<void> Function() action, {String? context}) async {
    try {
      await action();
      return null;
    } on AppException catch (e) {
      log(e, context: context);
      return Failure.fromException(e);
    } catch (e, st) {
      logUnhandled(e, st, context: context);
      return Failure.unknown;
    }
  }
}
