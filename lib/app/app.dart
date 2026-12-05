import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mysphere/app/router/app_router.dart';
import 'package:mysphere/app/theme/app_breakpoints.dart';
import 'package:mysphere/app/theme/app_theme.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/widgets/mpaise_lottie.dart';
import 'package:mysphere/features/modules/domain/app_feature_module.dart';
import 'package:mysphere/features/modules/presentation/providers/feature_modules_provider.dart';
import 'package:mysphere/features/settings/presentation/providers/app_settings_providers.dart';

class MpaiseApp extends ConsumerWidget {
  const MpaiseApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final fontFamily = ref.watch(fontFamilyProvider);
    final localeOption = ref.watch(appLocaleProvider);
    final router = ref.watch(appRouterProvider);

    final effectiveFont = localeOption.usesIndicOrRtlScript
        ? AppConstants.scriptSafeFont
        : fontFamily;

    final isRtl = localeOption.code == 'ar' || localeOption.code == 'ur';

    return MaterialApp.router(
      title: AppConstants.storeTitle,
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: AppTheme.light(effectiveFont),
      darkTheme: AppTheme.dark(effectiveFont),
      locale: localeOption.locale,
      supportedLocales: [for (final o in AppLocaleOption.all) o.locale],
      routerConfig: router,
      builder: (context, child) {
        return MpaiseSplashGate(
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: AppBreakpoints.maxTextScale,
            child: Directionality(
              textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        );
      },
    );
  }
}
