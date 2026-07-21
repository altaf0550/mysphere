import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/dialogs/app_dialog_manager.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/core/widgets/animated_button.dart';
import 'package:mysphere/core/widgets/custom_card.dart';
import 'package:mysphere/features/goals/presentation/providers/sinking_fund_provider.dart';
import 'package:mysphere/features/lend/presentation/providers/lend_provider.dart';
import 'package:mysphere/features/settings/presentation/providers/app_settings_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final fontFamily = ref.watch(fontFamilyProvider);
    final lends = ref.watch(lendRecordsProvider);
    final funds = ref.watch(sinkingFundsProvider);
    final portfolio = ref.watch(portfolioSummaryProvider);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Settings',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 4),
              Text(
                'Customize the app and manage your finance tools.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: context.textSecondary,
                    ),
              ),
              const SizedBox(height: 24),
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
                              color: _themeModeAccent(context, ThemeMode.system),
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
                        onSelectionChanged: (s) =>
                            ref.read(themeModeProvider.notifier).setMode(s.first),
                        style: ButtonStyle(
                          padding: const WidgetStatePropertyAll(
                            EdgeInsets.symmetric(vertical: 14),
                          ),
                          backgroundColor: WidgetStateProperty.resolveWith((states) {
                            if (states.contains(WidgetState.selected)) {
                              return _themeModeAccent(
                                context,
                                themeMode,
                              ).withValues(alpha: context.isDark ? 0.22 : 0.14);
                            }
                            return context.surfaceColor;
                          }),
                          foregroundColor: WidgetStateProperty.resolveWith((states) {
                            if (states.contains(WidgetState.selected)) {
                              return _themeModeAccent(context, themeMode);
                            }
                            return context.textSecondary;
                          }),
                          side: WidgetStateProperty.resolveWith((states) {
                            if (states.contains(WidgetState.selected)) {
                              return BorderSide(
                                color: _themeModeAccent(
                                  context,
                                  themeMode,
                                ).withValues(alpha: 0.35),
                              );
                            }
                            return BorderSide(color: context.borderColor);
                          }),
                          textStyle: WidgetStateProperty.resolveWith((states) {
                            return Theme.of(context).textTheme.labelLarge?.copyWith(
                                  fontWeight: states.contains(WidgetState.selected)
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                );
                          }),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: context.backgroundColor,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: _themeModeAccent(
                            context,
                            themeMode,
                          ).withValues(alpha: 0.16),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: _themeModeAccent(
                                context,
                                themeMode,
                              ).withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              _themeModeIcon(themeMode),
                              color: _themeModeAccent(context, themeMode),
                              size: 18,
                            ),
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
              _SectionTitle(title: 'Typography'),
              CustomCard(
                radius: 24,
                child: Column(
                  children: [
                    ...AppConstants.supportedFonts.map((font) {
                      final selected = font == fontFamily;
                      return InkWell(
                        onTap: () => ref.read(fontFamilyProvider.notifier).setFont(font),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Row(
                            children: [
                              Icon(
                                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                                color: selected ? context.inflowColor : context.textSecondary,
                                size: 18,
                              ),
                              const SizedBox(width: 12),
                              Text(font),
                            ],
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: context.backgroundColor,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          Text('Preview Text', style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 8),
                          Text(
                            'The quick brown fox jumps over the lazy dog. 0123456789',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: context.textSecondary,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              _SectionTitle(title: 'Finance Tools'),
              CustomCard(
                radius: 24,
                child: Column(
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(AppIcons.lend, color: context.inflowColor),
                      title: const Text('Split & Lend Tracker'),
                      subtitle: lends.maybeWhen(
                        data: (records) => Text(
                          records.isEmpty ? 'Cash, EMI & card purchases' : '${records.length} active records',
                        ),
                        orElse: () => const Text('Cash, EMI & card purchases'),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/lend'),
                    ),
                    const Divider(),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(AppIcons.portfolio, color: context.portfolioColor),
                      title: const Text('Investment Portfolio'),
                      subtitle: portfolio.maybeWhen(
                        data: (s) => Text(
                          s.investments.isEmpty
                              ? 'Mutual funds, stocks & chit funds'
                              : CurrencyFormatter.format(s.totalValue),
                        ),
                        orElse: () => const Text('Mutual funds, stocks & chit funds'),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/investments'),
                    ),
                    const Divider(),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(AppIcons.piggyBank, color: context.portfolioColor),
                      title: const Text('Sinking Funds'),
                      subtitle: funds.maybeWhen(
                        data: (items) => Text(
                          items.isEmpty ? 'Create long-term reserves' : '${items.length} active funds',
                        ),
                        orElse: () => const Text('Create long-term reserves'),
                      ),
                      trailing: TextButton(
                        onPressed: () => _showFundSheet(context, ref),
                        child: const Text('Add'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              _SectionTitle(title: 'Data'),
              CustomCard(
                radius: 24,
                child: Column(
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(AppIcons.settings, color: context.inflowColor),
                      title: const Text('Theme Mode'),
                      subtitle: Text(themeMode.name),
                    ),
                    const Divider(),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(AppIcons.wallet, color: context.portfolioColor),
                      title: const Text('Font Family'),
                      subtitle: Text(fontFamily),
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

  Future<void> _showFundSheet(BuildContext context, WidgetRef ref) async {
    final nameController = TextEditingController();
    final targetController = TextEditingController();
    var targetDate = DateTime.now().add(const Duration(days: 365));

    await AppDialogManager.showBottomSheet(
      context,
      title: 'New Sinking Fund',
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          24,
          0,
          24,
          MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Fund Name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: targetController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Target Amount',
                prefixText: '${AppConstants.currencySymbol} ',
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Target Date'),
              subtitle: Text(
                '${targetDate.day}/${targetDate.month}/${targetDate.year}',
              ),
              trailing: const Icon(AppIcons.calendar),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: targetDate,
                  firstDate: DateTime.now(),
                  lastDate: DateTime(2040),
                );
                if (picked != null) targetDate = picked;
              },
            ),
            const SizedBox(height: 20),
            AnimatedButton(
              label: 'Create Fund',
              onPressed: () async {
                final target =
                    double.tryParse(targetController.text.trim());
                if (target == null || nameController.text.trim().isEmpty) {
                  await AppDialogManager.error(
                    context,
                    title: 'Invalid Input',
                  );
                  return;
                }
                final ok =
                    await ref.read(sinkingFundControllerProvider.notifier).add(
                          name: nameController.text,
                          targetAmount: target,
                          targetDate: targetDate,
                        );
                if (context.mounted) {
                  Navigator.pop(context);
                  if (ok) {
                    await AppDialogManager.success(
                      context,
                      title: 'Sinking Fund Created',
                    );
                  }
                }
              },
            ),
          ],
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
