import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/l10n/app_copy.dart';
import 'package:mysphere/core/widgets/custom_card.dart';
import 'package:mysphere/features/modules/domain/app_feature_module.dart';
import 'package:mysphere/features/modules/presentation/providers/feature_modules_provider.dart';

/// Settings — turn optional product areas on/off without deleting data.
class FeatureModulesScreen extends ConsumerWidget {
  const FeatureModulesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(enabledModulesProvider);
    final cadence = ref.watch(incomeCadenceProvider);
    final copy = ref.watch(appCopyProvider);
    final canPop = GoRouter.of(context).canPop();

    return Scaffold(
      appBar: AppBar(
        title: Text(copy.featuresTitle),
        leading: canPop
            ? IconButton(
                onPressed: () => context.pop(),
                icon: const Icon(AppIcons.back),
              )
            : null,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
        children: [
          Text(
            copy.featuresIntro,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: context.textSecondary,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            copy.incomeRhythm,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: context.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          CustomCard(
            radius: 22,
            padding: const EdgeInsets.all(8),
            child: Column(
              children: [
                for (final c in IncomeCadence.values)
                  RadioListTile<IncomeCadence>(
                    value: c,
                    groupValue: cadence,
                    onChanged: (v) {
                      if (v != null) {
                        ref.read(incomeCadenceProvider.notifier).setCadence(v);
                      }
                    },
                    title: Text(
                      copy.cadenceTitleOf(c),
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(copy.cadenceSubtitleOf(c)),
                    activeColor: context.inflowColor,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            copy.alwaysOn,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: context.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          CustomCard(
            radius: 20,
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(AppIcons.transactions, color: context.inflowColor),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    copy.incomeExpense,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  'On',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: context.inflowColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            copy.optionalFeatures,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: context.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          CustomCard(
            radius: 22,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Column(
              children: [
                for (var i = 0; i < AppFeatureModule.values.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: context.borderColor),
                  SwitchListTile.adaptive(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    secondary: Icon(
                      AppFeatureModule.values[i].icon,
                      color: context.portfolioColor,
                    ),
                    title: Text(
                      AppFeatureModule.values[i].title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(AppFeatureModule.values[i].subtitle),
                    value: enabled.contains(AppFeatureModule.values[i]),
                    onChanged: (v) => ref
                        .read(enabledModulesProvider.notifier)
                        .setEnabled(AppFeatureModule.values[i], v),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
