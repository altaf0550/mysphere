import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/constants/app_currencies.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/dialogs/app_dialog_manager.dart';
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
                icon: const Icon(AppIcons.back),
              ),
            )
          : null,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, canPop ? 8 : 20, 20, 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!canPop) ...[
                Text(
                  'Settings',
                  style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Personalize how My Sphere looks and feels.',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: context.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 28),
              ],
              _SectionTitle(title: 'Preferences'),
              _SettingsCard(
                icon: _themeModeIcon(themeMode),
                accent: _themeModeAccent(context, themeMode),
                title: 'Theme Mode',
                subtitle: _themeModeDescription(themeMode),
                value: _themeModeTitle(themeMode),
                onTap: () => _showThemePicker(context, ref, themeMode),
              ),
              const SizedBox(height: 12),
              _SettingsCard(
                icon: AppIcons.coins,
                accent: context.inflowColor,
                title: 'Display Currency',
                subtitle: 'Used across balances, forms, and reports.',
                value: '${currency.symbol} ${currency.code}',
                onTap: () => _showCurrencyPicker(context, ref, currency),
              ),
              const SizedBox(height: 12),
              _SettingsCard(
                icon: Icons.text_fields_rounded,
                accent: context.portfolioColor,
                title: 'Typography',
                subtitle: 'Choose the font style used across the app.',
                value: fontFamily,
                onTap: () => _showFontPicker(context, ref, fontFamily),
              ),
              const SizedBox(height: 28),
              _SectionTitle(title: 'Money'),
              _SettingsCard(
                icon: AppIcons.calendar,
                accent: context.emiColor,
                title: 'Monthly income & bills',
                subtitle:
                    'Edit what repeats each month. Preview and approve when a fresh month starts.',
                value: 'Open',
                onTap: () => context.push('/settings/recurring'),
              ),
              const SizedBox(height: 28),
              _SectionTitle(title: 'Reports'),
              _SettingsCard(
                icon: AppIcons.receipt,
                accent: context.inflowColor,
                title: 'Statement & audit',
                subtitle:
                    'Bank-style statement and month-end PDF for the selected month.',
                value: 'Open',
                onTap: () => context.push('/reports'),
              ),
              const SizedBox(height: 28),
              _SectionTitle(title: 'Help'),
              _SettingsCard(
                icon: AppIcons.helpCircle,
                accent: context.warningColor,
                title: 'FAQs',
                subtitle:
                    'Clear answers about cashflow, EMI, cards, SIPs, and goals.',
                value: 'Open',
                onTap: () => context.push('/faq'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showThemePicker(
    BuildContext context,
    WidgetRef ref,
    ThemeMode selected,
  ) {
    return AppDialogManager.showBottomSheet(
      context,
      title: 'Theme Mode',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
        child: Column(
          children: ThemeMode.values.map((mode) {
            final isSelected = mode == selected;
            return _PickerTile(
              icon: _themeModeIcon(mode),
              accent: _themeModeAccent(context, mode),
              title: _themeModeTitle(mode),
              subtitle: _themeModeDescription(mode),
              selected: isSelected,
              onTap: () {
                ref.read(themeModeProvider.notifier).setMode(mode);
                Navigator.pop(context);
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  Future<void> _showCurrencyPicker(
    BuildContext context,
    WidgetRef ref,
    AppCurrency selected,
  ) {
    return AppDialogManager.showBottomSheet(
      context,
      title: 'Display Currency',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
        child: Column(
          children: AppCurrencies.all.map((item) {
            final isSelected = item.code == selected.code;
            return _PickerTile(
              icon: AppIcons.coins,
              accent: context.inflowColor,
              title: item.name,
              subtitle: item.code,
              trailingText: item.symbol,
              selected: isSelected,
              onTap: () {
                ref.read(selectedCurrencyProvider.notifier).setCurrency(item);
                Navigator.pop(context);
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  Future<void> _showFontPicker(
    BuildContext context,
    WidgetRef ref,
    String selected,
  ) {
    return AppDialogManager.showBottomSheet(
      context,
      title: 'Typography',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
        child: Column(
          children: AppConstants.supportedFonts.map((font) {
            final isSelected = font == selected;
            return _PickerTile(
              icon: Icons.text_fields_rounded,
              accent: context.portfolioColor,
              title: font,
              subtitle: 'Preview in $font',
              selected: isSelected,
              textStyle: TextStyle(fontFamily: font),
              onTap: () {
                ref.read(fontFamilyProvider.notifier).setFont(font);
                Navigator.pop(context);
              },
            );
          }).toList(),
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
      padding: const EdgeInsets.only(bottom: 14),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          color: context.textSecondary,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

/// Full-width settings row — large icon, bold title, generous padding.
class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CustomCard(
      radius: 28,
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
        child: Row(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(icon, color: accent, size: 30),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: context.textSecondary,
                      height: 1.35,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    value,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.chevron_right_rounded,
              color: context.textSecondary,
              size: 28,
            ),
          ],
        ),
      ),
    );
  }
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.trailingText,
    this.textStyle,
  });

  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;
  final String? trailingText;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: selected
                ? accent.withValues(alpha: 0.1)
                : context.surfaceColor,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: selected
                  ? accent.withValues(alpha: 0.35)
                  : context.borderColor,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: accent, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800)
                          .merge(textStyle),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: context.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailingText != null) ...[
                Text(
                  trailingText!,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 10),
              ],
              if (selected)
                Icon(AppIcons.checkCircle, color: accent, size: 28)
              else
                Icon(
                  Icons.chevron_right_rounded,
                  color: context.textSecondary,
                  size: 26,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
