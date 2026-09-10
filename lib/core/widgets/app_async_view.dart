import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mysphere/app/theme/app_spacing.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/widgets/app_button.dart';
import 'package:mysphere/core/widgets/app_shimmer.dart';

/// One place to render an [AsyncValue], so every screen gets a skeleton
/// loader, a retry-able error state and a real empty state.
///
/// Before this, Home was the only screen with either; everywhere else showed a
/// bare `CircularProgressIndicator` and `Text('Error: $e')`, which gave the
/// user no way to recover and no idea what went wrong.
class AppAsyncView<T> extends StatelessWidget {
  const AppAsyncView({
    super.key,
    required this.value,
    required this.data,
    this.skeleton,
    this.onRetry,
    this.errorTitle = 'Could not load this',
    this.isEmpty,
    this.empty,
  });

  final AsyncValue<T> value;

  /// Builds the loaded UI.
  final Widget Function(T data) data;

  /// Shown while loading. Defaults to a list skeleton, which is the right
  /// shape for most screens in this app.
  final Widget? skeleton;

  /// Wire this up wherever possible — an error state without a way out is
  /// just a dead end.
  final VoidCallback? onRetry;

  final String errorTitle;

  /// Lets a screen treat "loaded but nothing in it" as its own state.
  final bool Function(T data)? isEmpty;

  /// Shown when [isEmpty] returns true.
  final Widget? empty;

  @override
  Widget build(BuildContext context) {
    return value.when(
      skipLoadingOnRefresh: true,
      skipLoadingOnReload: true,
      loading: () => skeleton ?? const AppListSkeleton(),
      error: (error, _) => AppErrorState(
        title: errorTitle,
        message: describeError(error),
        onRetry: onRetry,
      ),
      data: (resolved) {
        if (isEmpty != null && isEmpty!(resolved) && empty != null) {
          return empty!;
        }
        return data(resolved);
      },
    );
  }
}

/// Turn an exception into something a person can act on.
///
/// Raw `toString()` output leaks stack frames and plugin internals into the
/// UI, so the common failures are mapped to plain language and anything
/// unrecognised falls back to a generic line rather than the raw object.
String describeError(Object error) {
  final raw = error.toString();
  final lower = raw.toLowerCase();

  if (lower.contains('permission-denied') ||
      lower.contains('permission denied')) {
    return 'You do not have access to this data. Try signing in again.';
  }
  if (lower.contains('unavailable') ||
      lower.contains('network') ||
      lower.contains('socketexception') ||
      lower.contains('failed host lookup')) {
    return 'No connection. Check your network and try again.';
  }
  if (lower.contains('deadline-exceeded') || lower.contains('timeout')) {
    return 'That took too long. Try again in a moment.';
  }
  if (lower.contains('unauthenticated')) {
    return 'Your session expired. Sign in again to continue.';
  }

  // Firebase exceptions carry a readable message after the bracketed code.
  final match = RegExp(r'\]\s*(.+)$').firstMatch(raw);
  final tail = match?.group(1)?.trim();
  if (tail != null && tail.isNotEmpty && tail.length < 160) return tail;

  return 'Something went wrong. Please try again.';
}

/// Error state with a retry. Sized to work both full-screen and inside a
/// section of a larger screen.
class AppErrorState extends StatelessWidget {
  const AppErrorState({
    super.key,
    this.title = 'Could not load this',
    this.message,
    this.onRetry,
    this.icon = Icons.cloud_off_rounded,
    this.compact = false,
  });

  final String title;
  final String? message;
  final VoidCallback? onRetry;
  final IconData icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return AppMessageState(
      icon: icon,
      iconColor: context.outflowColor,
      title: title,
      message: message,
      compact: compact,
      action: onRetry == null
          ? null
          : AppButton.secondary(
              label: 'Try again',
              icon: Icons.refresh_rounded,
              fullWidth: false,
              size: AppButtonSize.medium,
              onPressed: onRetry,
            ),
    );
  }
}

/// Empty state. Always give it an action if one exists — an empty screen with
/// no next step is the most common dead end in an app like this.
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.actionIcon,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final IconData? actionIcon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return AppMessageState(
      icon: icon,
      iconColor: context.inflowColor,
      title: title,
      message: message,
      compact: compact,
      action: (actionLabel == null || onAction == null)
          ? null
          : AppButton(
              label: actionLabel!,
              icon: actionIcon,
              fullWidth: false,
              size: AppButtonSize.medium,
              onPressed: onAction,
            ),
    );
  }
}

/// Shared layout behind the empty and error states.
///
/// Scrollable and height-aware on purpose: these render inside sheets and
/// above the keyboard, which is exactly where a centred `Column` overflows.
class AppMessageState extends StatelessWidget {
  const AppMessageState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.iconColor,
    this.action,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Color? iconColor;
  final Widget? action;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final accent = iconColor ?? context.inflowColor;

    return LayoutBuilder(
      builder: (context, constraints) {
        // Below this the illustration is the first thing to go, since the
        // words are what the user actually needs.
        final tight = compact || constraints.maxHeight < 260;
        final minHeight = constraints.hasBoundedHeight
            ? constraints.maxHeight
            : 0.0;

        return SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: tight ? AppSpacing.md : AppSpacing.xxl,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (minHeight - (tight ? 32 : 80)).clamp(
                0,
                double.infinity,
              ),
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (!tight) ...[
                    Container(
                      width: 72,
                      height: 72,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: accent.withValues(
                          alpha: context.isDark ? 0.18 : 0.10,
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, size: 32, color: accent),
                    ),
                    AppGap.lg,
                  ],
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (message != null) ...[
                    AppGap.xs,
                    Text(
                      message!,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: context.textSecondary,
                      ),
                    ),
                  ],
                  if (action != null) ...[AppGap.lg, action!],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Default loading skeleton: shimmering rows in the shape of a list.
class AppListSkeleton extends StatelessWidget {
  const AppListSkeleton({
    super.key,
    this.itemCount = 6,
    this.itemHeight = 72,
    this.padding = const EdgeInsets.fromLTRB(
      AppSpacing.md,
      AppSpacing.xs,
      AppSpacing.md,
      AppSpacing.scrollBottom,
    ),
    this.header,
  });

  final int itemCount;
  final double itemHeight;
  final EdgeInsets padding;

  /// Extra shimmer above the rows, for screens with a summary strip.
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: padding,
        children: [
          if (header != null) ...[header!, AppGap.md],
          for (var i = 0; i < itemCount; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: ShimmerListTile(height: itemHeight),
            ),
        ],
      ),
    );
  }
}

/// Loading skeleton shaped like the credit-card list: card faces, not rows.
class AppCardSkeleton extends StatelessWidget {
  const AppCardSkeleton({
    super.key,
    this.itemCount = 2,
    this.height = 240,
    this.padding = const EdgeInsets.fromLTRB(
      AppSpacing.md,
      AppSpacing.xs,
      AppSpacing.md,
      AppSpacing.scrollBottom,
    ),
    this.showSummary = true,
  });

  final int itemCount;
  final double height;
  final EdgeInsets padding;
  final bool showSummary;

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: padding,
        children: [
          if (showSummary) ...[
            Row(
              children: [
                for (var i = 0; i < 3; i++) ...[
                  if (i > 0) AppGap.hSm,
                  const Expanded(
                    child: ShimmerBox(height: 66, radius: AppRadius.md),
                  ),
                ],
              ],
            ),
            AppGap.lg,
          ],
          for (var i = 0; i < itemCount; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.lg),
              child: ShimmerBox(height: height, radius: AppRadius.xxxl),
            ),
        ],
      ),
    );
  }
}
