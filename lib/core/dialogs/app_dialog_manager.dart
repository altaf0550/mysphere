import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';

enum AppDialogType { success, error, confirm, info }

class AppDialogConfig {
  const AppDialogConfig({
    required this.title,
    this.message,
    this.type = AppDialogType.info,
    this.confirmLabel = 'OK',
    this.cancelLabel = 'Cancel',
    this.onConfirm,
    this.onCancel,
    this.icon,
  });

  final String title;
  final String? message;
  final AppDialogType type;
  final String confirmLabel;
  final String cancelLabel;
  final VoidCallback? onConfirm;
  final VoidCallback? onCancel;
  final IconData? icon;
}

class AppDialogManager {
  AppDialogManager._();

  static Future<bool?> show(
    BuildContext context,
    AppDialogConfig config,
  ) {
    return showGeneralDialog<bool>(
      context: context,
      barrierDismissible: config.type != AppDialogType.confirm,
      barrierLabel: config.title,
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (ctx, animation, secondaryAnimation) {
        return Center(
          child: _AppDialogContent(config: config),
        );
      },
      transitionBuilder: (ctx, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return BackdropFilter(
          filter: ColorFilter.mode(
            Colors.black.withValues(alpha: 0.1 * curved.value),
            BlendMode.srcOver,
          ),
          child: FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.88, end: 1).animate(curved),
              child: child,
            ),
          ),
        );
      },
    );
  }

  static Future<bool?> success(
    BuildContext context, {
    required String title,
    String? message,
    VoidCallback? onConfirm,
  }) =>
      show(
        context,
        AppDialogConfig(
          title: title,
          message: message,
          type: AppDialogType.success,
          onConfirm: onConfirm,
        ),
      );

  static Future<bool?> error(
    BuildContext context, {
    required String title,
    String? message,
  }) =>
      show(
        context,
        AppDialogConfig(
          title: title,
          message: message,
          type: AppDialogType.error,
        ),
      );

  static Future<bool?> confirm(
    BuildContext context, {
    required String title,
    String? message,
    String confirmLabel = 'Confirm',
    String cancelLabel = 'Cancel',
  }) =>
      show(
        context,
        AppDialogConfig(
          title: title,
          message: message,
          type: AppDialogType.confirm,
          confirmLabel: confirmLabel,
          cancelLabel: cancelLabel,
        ),
      );

  static Future<T?> showBottomSheet<T>(
    BuildContext context, {
    required String title,
    required Widget child,
    bool isDismissible = true,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      isDismissible: isDismissible,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _AppBottomSheet(title: title, child: child),
    );
  }
}

class _AppDialogContent extends StatelessWidget {
  const _AppDialogContent({required this.config});

  final AppDialogConfig config;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = _resolveIcon(context);
    return Material(
      color: Colors.transparent,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 32),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: context.borderColor),
          boxShadow: [context.cardShadow],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 28),
            ).animate().scale(duration: 300.ms, curve: Curves.easeOutBack),
            const SizedBox(height: 16),
            Text(
              config.title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (config.message != null) ...[
              const SizedBox(height: 8),
              Text(
                config.message!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: context.textSecondary,
                    ),
              ),
            ],
            const SizedBox(height: 24),
            Row(
              children: [
                if (config.type == AppDialogType.confirm) ...[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        config.onCancel?.call();
                        Navigator.of(context).pop(false);
                      },
                      child: Text(config.cancelLabel),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: FilledButton(
                    onPressed: () {
                      config.onConfirm?.call();
                      Navigator.of(context).pop(true);
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: color,
                      foregroundColor: _buttonForeground(color),
                      minimumSize: const Size.fromHeight(56),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    child: Text(config.confirmLabel),
                  ),
                ),
              ],
            ),
          ],
        ),
      ).animate().fadeIn(duration: 200.ms),
    );
  }

  (IconData, Color) _resolveIcon(BuildContext context) {
    if (config.icon != null) {
      return (config.icon!, context.inflowColor);
    }
    return switch (config.type) {
      AppDialogType.success => (AppIcons.checkCircle, context.inflowColor),
      AppDialogType.error => (AppIcons.alertCircle, context.outflowColor),
      AppDialogType.confirm => (AppIcons.helpCircle, context.textPrimary),
      AppDialogType.info => (AppIcons.info, context.inflowColor),
    };
  }

  Color _buttonForeground(Color background) {
    return background.computeLuminance() > 0.45 ? Colors.black : Colors.white;
  }
}

class _AppBottomSheet extends StatelessWidget {
  const _AppBottomSheet({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final bottomInset = media.viewInsets.bottom;
    // Keep sheet within the visible area above the keyboard.
    final maxHeight = (media.size.height - bottomInset) * 0.9;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Padding(
          padding: const EdgeInsets.only(top: 24),
          child: Material(
            color: context.surfaceColor,
            elevation: 0,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
              side: BorderSide(color: context.borderColor),
            ),
            child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.borderColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(AppIcons.close),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.only(bottom: 24),
                  child: child,
                ),
              ),
            ],
          ),
          ),
        ),
      ),
    ).animate().slideY(begin: 0.15, duration: 300.ms, curve: Curves.easeOutCubic);
  }
}
