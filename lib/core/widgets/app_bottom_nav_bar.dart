import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/theme/app_motion.dart';
import 'package:mysphere/app/theme/app_spacing.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_icons.dart';

class FabAboveBottomNavLocation extends FloatingActionButtonLocation {
  const FabAboveBottomNavLocation();

  static const _horizontalMargin = 22.0;

  @override
  Offset getOffset(ScaffoldPrelayoutGeometry geometry) {
    final fabSize = geometry.floatingActionButtonSize;
    final bottomInset =
        geometry.minInsets.bottom +
        AppSize.bottomNavBottomPadding +
        AppSpacing.sm +
        AppSize.bottomNavHeight +
        AppSize.bottomNavGap;

    return Offset(
      geometry.scaffoldSize.width - fabSize.width - _horizontalMargin,
      geometry.scaffoldSize.height - fabSize.height - bottomInset,
    );
  }
}

class AppBottomNavBar extends StatelessWidget {
  const AppBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onDestinationSelected,
  });

  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;

  static const _destinations = [
    _NavDestination(icon: AppIcons.dashboard, label: 'Home'),
    _NavDestination(icon: AppIcons.transactions, label: 'Records'),
    _NavDestination(icon: AppIcons.analytics, label: 'Analytics'),
    _NavDestination(icon: AppIcons.user, label: 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: ClipRRect(
        borderRadius: AppRadius.brXxxl,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            height: AppSize.bottomNavHeight,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
            decoration: BoxDecoration(
              color: context.surfaceColor.withValues(alpha: 0.92),
              borderRadius: AppRadius.brXxxl,
              border: Border.all(
                color: context.borderColor.withValues(alpha: 0.7),
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(
                    0xFF0F172A,
                  ).withValues(alpha: context.isDark ? 0.35 : 0.08),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              children: List.generate(_destinations.length, (index) {
                return Expanded(
                  child: _NavItem(
                    destination: _destinations[index],
                    selected: currentIndex == index,
                    onTap: () => onDestinationSelected(index),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

class AppAddButton extends StatefulWidget {
  const AppAddButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  State<AppAddButton> createState() => _AppAddButtonState();
}

class _AppAddButtonState extends State<AppAddButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: () {
        HapticFeedback.mediumImpact();
        widget.onPressed();
      },
      child: AnimatedScale(
        scale: _pressed ? 0.94 : 1,
        duration: AppMotion.instant,
        child: Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                context.inflowColor,
                context.inflowColor.withValues(alpha: 0.82),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: context.inflowColor.withValues(alpha: 0.35),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
            border: Border.all(
              color: Colors.white.withValues(
                alpha: context.isDark ? 0.12 : 0.25,
              ),
              width: 2,
            ),
          ),
          child: const Icon(AppIcons.add, color: Colors.white, size: 28),
        ),
      ),
    );
  }
}

class _NavDestination {
  const _NavDestination({required this.icon, required this.label});

  final IconData icon;
  final String label;
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final _NavDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = context.inflowColor;
    final color = selected ? accent : context.textSecondary;

    return Semantics(
      label: destination.label,
      button: true,
      selected: selected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          borderRadius: AppRadius.brXl,
          child: AnimatedContainer(
            duration: AppMotion.normal,
            curve: AppMotion.standard,
            margin: const EdgeInsets.symmetric(
              horizontal: 2,
              vertical: AppSpacing.xxs,
            ),
            decoration: BoxDecoration(
              color: selected
                  ? accent.withValues(alpha: 0.12)
                  : Colors.transparent,
              borderRadius: AppRadius.brXl,
            ),
            // The bar is a fixed 62px with a 10px label, so unbounded scaling
            // clips it. Clamped rather than switched off: large-text users
            // still get a size bump, just one that fits.
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.2,
              child: ExcludeSemantics(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // A hair of lift on the selected icon, so the change
                      // registers as movement and not only as colour.
                      AnimatedScale(
                        scale: selected ? 1.08 : 1.0,
                        duration: AppMotion.normal,
                        curve: AppMotion.spring,
                        child: Icon(destination.icon, size: 20, color: color),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        destination.label,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: color,
                          fontSize: 10,
                          height: 1,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class QuickActionSheet {
  QuickActionSheet._();

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const _QuickActionSheetContent(),
    );
  }
}

class _QuickActionSheetContent extends StatelessWidget {
  const _QuickActionSheetContent();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: AppRadius.brXxl,
        border: Border.all(color: context.borderColor),
        boxShadow: [context.cardShadow],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: context.borderColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text('Quick Add', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(
                'Choose what you want to record',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: _QuickActionTile(
                      icon: AppIcons.arrowUpRight,
                      label: 'Income',
                      subtitle: 'Salary, business',
                      color: context.inflowColor,
                      onTap: () {
                        Navigator.pop(context);
                        context.push('/transactions/add?type=income');
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _QuickActionTile(
                      icon: AppIcons.trendingDown,
                      label: 'Expense',
                      subtitle: 'Bills, shopping',
                      color: context.outflowColor,
                      onTap: () {
                        Navigator.pop(context);
                        context.push('/transactions/add?type=expense');
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _QuickActionTile(
                      icon: AppIcons.lend,
                      label: 'Split & Lend',
                      subtitle: 'Cash, EMI, card',
                      color: context.portfolioColor,
                      onTap: () {
                        Navigator.pop(context);
                        context.push('/lend');
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _QuickActionTile(
                      icon: AppIcons.portfolio,
                      label: 'Investment',
                      subtitle: 'MF, stocks, chit',
                      color: context.emiColor,
                      onTap: () {
                        Navigator.pop(context);
                        context.push('/investments');
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ).animate().slideY(
      begin: 0.12,
      duration: 280.ms,
      curve: Curves.easeOutCubic,
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        borderRadius: AppRadius.brXl,
        child: Ink(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: AppRadius.brXl,
            border: Border.all(color: color.withValues(alpha: 0.18)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: AppRadius.brMd,
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              const SizedBox(height: 12),
              Text(
                label,
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
