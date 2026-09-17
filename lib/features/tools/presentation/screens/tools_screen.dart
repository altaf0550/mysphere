import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/theme/app_breakpoints.dart';
import 'package:mysphere/app/theme/app_spacing.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/widgets/app_card.dart';
import 'package:mysphere/core/widgets/app_stagger.dart';

class ToolsScreen extends StatelessWidget {
  const ToolsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tools'),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(AppIcons.back),
          tooltip: 'Back',
        ),
      ),
      body: SafeArea(
        top: false,
        child: AppPageWidth(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.scrollBottom,
            ),
            children: AppStagger.children([
              Text(
                'Everyday calculators for money you already track.',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: context.textSecondary),
              ),
              AppGap.lg,
              const _SimpleInterestToolCard(),
            ]),
          ),
        ),
      ),
    );
  }
}

class _SimpleInterestToolCard extends StatelessWidget {
  const _SimpleInterestToolCard();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      radius: AppRadius.xxl,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      onTap: () => context.push('/tools/interest'),
      semanticLabel:
          'Simple interest. Calculate simple interest on your loans and saving schemes.',
      child: SizedBox(
        height: 168,
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 88),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Simple Interest',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  AppGap.sm,
                  Text(
                    'Calculate simple interest on your loans and saving schemes',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: context.textSecondary,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
            const Positioned(right: 0, bottom: 0, child: _ToolArt()),
          ],
        ),
      ),
    );
  }
}

class _ToolArt extends StatelessWidget {
  const _ToolArt();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 108,
      height: 88,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            bottom: 8,
            child: Container(
              width: 64,
              height: 72,
              decoration: BoxDecoration(
                color: context.inflowColor.withValues(
                  alpha: context.isDark ? 0.22 : 0.16,
                ),
                borderRadius: AppRadius.brLg,
              ),
              child: Icon(
                AppIcons.receipt,
                color: context.inflowColor,
                size: 32,
              ),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: 56,
              height: 64,
              decoration: BoxDecoration(
                color: context.portfolioColor.withValues(
                  alpha: context.isDark ? 0.28 : 0.18,
                ),
                borderRadius: AppRadius.brLg,
                border: Border.all(color: context.surfaceColor, width: 3),
              ),
              child: Icon(
                AppIcons.calculator,
                color: context.portfolioColor,
                size: 28,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
