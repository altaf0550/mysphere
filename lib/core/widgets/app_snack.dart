import 'package:flutter/material.dart';
import 'package:mysphere/app/theme/app_spacing.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';

/// Lightweight confirmations, so small actions stop opening modal dialogs.
///
/// "Copied", "Reminder sent", "Filter cleared" do not deserve a dialog the
/// user has to dismiss. Anything that needs a decision still goes through
/// `AppDialogManager`.
class AppSnack {
  AppSnack._();

  static void success(
    BuildContext context,
    String message, {
    SnackBarAction? action,
  }) => _show(
    context,
    message,
    icon: Icons.check_circle_outline_rounded,
    iconColor: context.inflowColor,
    action: action,
  );

  static void error(
    BuildContext context,
    String message, {
    SnackBarAction? action,
  }) => _show(
    context,
    message,
    icon: Icons.error_outline_rounded,
    iconColor: context.outflowColor,
    // Failures need longer to read than confirmations.
    duration: const Duration(seconds: 5),
    action: action,
  );

  static void info(
    BuildContext context,
    String message, {
    SnackBarAction? action,
  }) => _show(
    context,
    message,
    icon: Icons.info_outline_rounded,
    iconColor: context.portfolioColor,
    action: action,
  );

  /// Undo prompt. Keeps the snack up longer, since the user has to decide.
  static void undo(
    BuildContext context,
    String message, {
    required VoidCallback onUndo,
  }) => _show(
    context,
    message,
    icon: Icons.history_rounded,
    iconColor: context.warningColor,
    duration: const Duration(seconds: 6),
    action: SnackBarAction(label: 'Undo', onPressed: onUndo),
  );

  static void _show(
    BuildContext context,
    String message, {
    required IconData icon,
    required Color iconColor,
    Duration duration = const Duration(seconds: 3),
    SnackBarAction? action,
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;

    // Replace rather than queue: a stack of snacks from rapid taps is worse
    // than only seeing the latest result.
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        duration: duration,
        action: action,
        content: Row(
          children: [
            Icon(icon, size: 18, color: iconColor),
            AppGap.hXs,
            Expanded(child: Text(message, maxLines: 3)),
          ],
        ),
      ),
    );
  }
}
