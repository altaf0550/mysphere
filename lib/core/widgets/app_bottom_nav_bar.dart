import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/theme/app_motion.dart';
import 'package:mysphere/app/theme/app_spacing.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/l10n/app_copy.dart';
import 'package:mysphere/features/modules/domain/app_feature_module.dart';
import 'package:mysphere/features/modules/presentation/providers/feature_modules_provider.dart';

class FabAboveBottomNavLocation extends FloatingActionButtonLocation {
  const FabAboveBottomNavLocation();

  @override
  Offset getOffset(ScaffoldPrelayoutGeometry geometry) {
    final fabSize = geometry.floatingActionButtonSize;
    // Prefer viewPadding — Scaffold minInsets.bottom can be 0 when padding was
    // consumed elsewhere, which dropped the FAB onto the floating nav pill.
    final systemBottom = math.max(
      geometry.minViewPadding.bottom,
      geometry.minInsets.bottom,
    );
    final bottomInset = AppSize.fabBottomOffset(systemBottom);

    return Offset(
      geometry.scaffoldSize.width - fabSize.width - AppSize.bottomNavInset,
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

  static const _blurSigma = 16.0;

  @override
  Widget build(BuildContext context) {
    final surfaceAlpha = context.isDark ? 0.82 : 0.92;
    final chipFill = context.inflowColor.withValues(
      alpha: context.isDark ? 0.22 : 0.12,
    );

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(
        AppSize.bottomNavInset,
        0,
        AppSize.bottomNavInset,
        AppSize.bottomNavBottomPadding,
      ),
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: AppRadius.brPill,
            boxShadow: [context.softShadow],
          ),
          child: ClipRRect(
            borderRadius: AppRadius.brPill,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: _blurSigma, sigmaY: _blurSigma),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: context.surfaceColor.withValues(alpha: surfaceAlpha),
                  borderRadius: AppRadius.brPill,
                  border: Border.all(
                    color: context.borderColor.withValues(alpha: 0.7),
                  ),
                ),
                child: SizedBox(
                  height: AppSize.bottomNavHeight,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xxs),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final tabWidth =
                            constraints.maxWidth / _destinations.length;
                        return Stack(
                          children: [
                            AnimatedPositioned(
                              duration: AppMotion.normal,
                              curve: AppMotion.standard,
                              left: tabWidth * currentIndex,
                              width: tabWidth,
                              top: 0,
                              bottom: 0,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: chipFill,
                                  borderRadius: AppRadius.brPill,
                                ),
                              ),
                            ),
                            Row(
                              children: [
                                for (var i = 0; i < _destinations.length; i++)
                                  Expanded(
                                    child: _NavItem(
                                      destination: _destinations[i],
                                      selected: currentIndex == i,
                                      onTap: () => onDestinationSelected(i),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        );
                      },
                    ),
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
          borderRadius: AppRadius.brPill,
          // The bar is a fixed 62px with a 10px label, so unbounded scaling
          // clips it. Clamped rather than switched off: large-text users
          // still get a size bump, just one that fits.
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.2,
            child: ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.hair,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AnimatedScale(
                      scale: selected ? 1.08 : 1.0,
                      duration: AppMotion.normal,
                      curve: AppMotion.spring,
                      child: Icon(destination.icon, size: 20, color: color),
                    ),
                    const SizedBox(height: AppSpacing.hair),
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

class _QuickActionSheetContent extends ConsumerWidget {
  const _QuickActionSheetContent();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lendOn = ref.watch(moduleLendEnabledProvider);
    final investOn = ref.watch(moduleInvestmentsEnabledProvider);
    final cadence = ref.watch(incomeCadenceProvider);
    final copy = ref.watch(appCopyProvider);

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
              Text(copy.quickAdd, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(
                copy.quickAddHint,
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
                      label: copy.income,
                      subtitle: cadence.quickAddIncomeSubtitle,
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
                      label: copy.expense,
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
              if (lendOn || investOn) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: lendOn
                          ? _QuickActionTile(
                              icon: AppIcons.lend,
                              label: 'Split & Lend',
                              subtitle: 'Cash, EMI, card',
                              color: context.portfolioColor,
                              onTap: () {
                                Navigator.pop(context);
                                context.push('/lend');
                              },
                            )
                          : const SizedBox.shrink(),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: investOn
                          ? _QuickActionTile(
                              icon: AppIcons.portfolio,
                              label: 'Investment',
                              subtitle: 'MF, stocks, chit',
                              color: context.emiColor,
                              onTap: () {
                                Navigator.pop(context);
                                context.push('/investments');
                              },
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ],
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
