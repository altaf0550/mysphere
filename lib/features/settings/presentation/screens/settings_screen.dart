import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/constants/app_currencies.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/widgets/app_icon_badge.dart';
import 'package:mysphere/core/widgets/custom_card.dart';
import 'package:mysphere/features/settings/presentation/providers/app_settings_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final fontFamily = ref.watch(fontFamilyProvider);
    final currency = ref.watch(selectedCurrencyProvider);
    final canPop = GoRouter.of(context).canPop();

    return Scaffold(
      appBar: canPop
          ? AppBar(
              title: const Text('Settings'),
              leading: IconButton(
                onPressed: () => context.pop(),
                icon: const Icon(AppIcons.close),
              ),
            )
          : null,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, canPop ? 8 : 16, 20, 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!canPop) ...[
                Text(
                  'Settings',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'Customize appearance and typography.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: context.textSecondary,
                      ),
                ),
                const SizedBox(height: 24),
              ],
              _SectionTitle(title: 'Appearance'),
              CustomCard(
                radius: 24,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Theme Mode',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Choose how MySphere adapts across light and dark surfaces.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: context.textSecondary,
                          ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<ThemeMode>(
                        segments: [
                          ButtonSegment(
                            value: ThemeMode.system,
                            icon: Icon(
                              AppIcons.monitor,
                              size: 18,
                              color:
                                  _themeModeAccent(context, ThemeMode.system),
                            ),
                            label: const Text('System'),
                          ),
                          ButtonSegment(
                            value: ThemeMode.light,
                            icon: Icon(
                              AppIcons.sun,
                              size: 18,
                              color: _themeModeAccent(context, ThemeMode.light),
                            ),
                            label: const Text('Light'),
                          ),
                          ButtonSegment(
                            value: ThemeMode.dark,
                            icon: Icon(
                              AppIcons.moon,
                              size: 18,
                              color: _themeModeAccent(context, ThemeMode.dark),
                            ),
                            label: const Text('Dark'),
                          ),
                        ],
                        selected: {themeMode},
                        onSelectionChanged: (s) => ref
                            .read(themeModeProvider.notifier)
                            .setMode(s.first),
                        style: ButtonStyle(
                          padding: const WidgetStatePropertyAll(
                            EdgeInsets.symmetric(vertical: 14),
                          ),
                          backgroundColor:
                              WidgetStateProperty.resolveWith((states) {
                            if (states.contains(WidgetState.selected)) {
                              return _themeModeAccent(context, themeMode)
                                  .withValues(
                                      alpha: context.isDark ? 0.22 : 0.14);
                            }
                            return context.surfaceColor;
                          }),
                          foregroundColor:
                              WidgetStateProperty.resolveWith((states) {
                            if (states.contains(WidgetState.selected)) {
                              return _themeModeAccent(context, themeMode);
                            }
                            return context.textSecondary;
                          }),
                          side: WidgetStateProperty.resolveWith((states) {
                            if (states.contains(WidgetState.selected)) {
                              return BorderSide(
                                color: _themeModeAccent(context, themeMode)
                                    .withValues(alpha: 0.55),
                              );
                            }
                            return BorderSide(color: context.borderColor);
                          }),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: context.backgroundColor,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: context.borderColor),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _themeModeIcon(themeMode),
                            color: _themeModeAccent(context, themeMode),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _themeModeTitle(themeMode),
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _themeModeDescription(themeMode),
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(color: context.textSecondary),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              _SectionTitle(title: 'Currency'),
              CustomCard(
                radius: 24,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Display Currency',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Choose the currency symbol shown across balances, forms, and reports.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: context.textSecondary,
                          ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: context.backgroundColor,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: context.borderColor),
                      ),
                      child: Row(
                        children: [
                          AppIconBadge(
                            icon: AppIcons.coins,
                            accentColor: context.inflowColor,
                            isActive: true,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  currency.label,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  currency.code,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(color: context.textSecondary),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            currency.symbol,
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(
                                  color: context.inflowColor,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    ...AppCurrencies.all.map((item) {
                      final selected = currency.code == item.code;
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Container(
                          width: 44,
                          height: 44,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: selected
                                ? context.inflowColor
                                    .withValues(alpha: 0.12)
                                : context.backgroundColor,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: selected
                                  ? context.inflowColor
                                      .withValues(alpha: 0.35)
                                  : context.borderColor,
                            ),
                          ),
                          child: Text(
                            item.symbol,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: selected
                                      ? context.inflowColor
                                      : context.textPrimary,
                                ),
                          ),
                        ),
                        title: Text(
                          item.name,
                          style: TextStyle(
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                        subtitle: Text(item.code),
                        trailing: selected
                            ? Icon(AppIcons.checkCircle,
                                color: context.inflowColor)
                            : null,
                        onTap: () => ref
                            .read(selectedCurrencyProvider.notifier)
                            .setCurrency(item),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              _SectionTitle(title: 'Typography'),
              CustomCard(
                radius: 24,
                child: Column(
                  children: [
                    ...AppConstants.supportedFonts.map((font) {
                      final selected = fontFamily == font;
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          font,
                          style: TextStyle(
                            fontFamily: font,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                        trailing: selected
                            ? Icon(AppIcons.checkCircle,
                                color: context.portfolioColor)
                            : null,
                        onTap: () => ref
                            .read(fontFamilyProvider.notifier)
                            .setFont(font),
                      );
                    }),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: context.backgroundColor,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'Preview Text',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'The quick brown fox jumps over the lazy dog. 0123456789',
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: context.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Color _themeModeAccent(BuildContext context, ThemeMode mode) {
  return switch (mode) {
    ThemeMode.system => context.portfolioColor,
    ThemeMode.light => context.inflowColor,
    ThemeMode.dark => context.outflowColor,
  };
}

IconData _themeModeIcon(ThemeMode mode) {
  return switch (mode) {
    ThemeMode.system => AppIcons.monitor,
    ThemeMode.light => AppIcons.sun,
    ThemeMode.dark => AppIcons.moon,
  };
}

String _themeModeTitle(ThemeMode mode) {
  return switch (mode) {
    ThemeMode.system => 'System Default',
    ThemeMode.light => 'Light Theme',
    ThemeMode.dark => 'Dark Theme',
  };
}

String _themeModeDescription(ThemeMode mode) {
  return switch (mode) {
    ThemeMode.system => 'Follows your device appearance automatically.',
    ThemeMode.light => 'Uses bright surfaces with calm teal accents.',
    ThemeMode.dark => 'Uses dark surfaces with high-contrast highlights.',
  };
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: context.textSecondary,
            ),
      ),
    );
  }
}
