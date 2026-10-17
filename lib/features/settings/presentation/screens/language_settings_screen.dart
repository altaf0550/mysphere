import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/l10n/app_copy.dart';
import 'package:mysphere/core/widgets/custom_card.dart';
import 'package:mysphere/features/modules/domain/app_feature_module.dart';
import 'package:mysphere/features/modules/presentation/providers/feature_modules_provider.dart';
import 'package:mysphere/features/settings/presentation/providers/app_settings_providers.dart';

class LanguageSettingsScreen extends ConsumerWidget {
  const LanguageSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(appLocaleProvider);
    final copy = ref.watch(appCopyProvider);
    final canPop = GoRouter.of(context).canPop();

    return Scaffold(
      appBar: AppBar(
        title: Text(copy.languageTitle),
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
            copy.languageIntro,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: context.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          CustomCard(
            radius: 22,
            padding: const EdgeInsets.all(8),
            child: Column(
              children: [
                for (final option in AppLocaleOption.all) ...[
                  ListTile(
                    leading: Icon(
                      selected.code == option.code
                          ? AppIcons.checkCircle
                          : Icons.language_rounded,
                      color: selected.code == option.code
                          ? context.inflowColor
                          : context.textSecondary,
                    ),
                    title: Text(
                      option.englishName,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(option.nativeName),
                    onTap: () async {
                      await ref
                          .read(appLocaleProvider.notifier)
                          .setLocale(option);
                      if (option.usesIndicOrRtlScript) {
                        await ref
                            .read(fontFamilyProvider.notifier)
                            .setFont(AppConstants.scriptSafeFont);
                      }
                    },
                  ),
                  if (option != AppLocaleOption.all.last)
                    Divider(height: 1, color: context.borderColor),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Full translation of every screen is rolling out. Labels and system '
            'direction update now; more copy follows.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: context.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
