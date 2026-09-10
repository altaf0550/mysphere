import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mysphere/app/router/app_router.dart';
import 'package:mysphere/app/theme/app_breakpoints.dart';
import 'package:mysphere/app/theme/app_theme.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/features/settings/presentation/providers/app_settings_providers.dart';

class MySphereApp extends ConsumerWidget {
  const MySphereApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final fontFamily = ref.watch(fontFamilyProvider);
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: AppConstants.storeTitle,
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: AppTheme.light(fontFamily),
      darkTheme: AppTheme.dark(fontFamily),
      routerConfig: router,
      builder: (context, child) {
        // The OS text-size setting is honoured, but capped: fields, chips and
        // the nav bar have fixed heights, and past this factor their contents
        // clip. Applied once here so no screen has to think about it.
        return MediaQuery.withClampedTextScaling(
          maxScaleFactor: AppBreakpoints.maxTextScale,
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
