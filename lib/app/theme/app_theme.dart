import 'package:flutter/material.dart';
import 'package:mysphere/app/theme/app_motion.dart';
import 'package:mysphere/app/theme/app_spacing.dart';
import 'package:mysphere/app/theme/app_tokens.dart';
import 'package:mysphere/app/theme/typography.dart';

class AppTheme {
  AppTheme._();

  static ThemeData light(String fontFamily) =>
      _build(fontFamily, Brightness.light);

  static ThemeData dark(String fontFamily) =>
      _build(fontFamily, Brightness.dark);

  /// Light and dark differ only in their [AppTokens], so both themes come out
  /// of one builder. Anything that needs a hand-picked per-brightness value
  /// reads it off [t] rather than branching here.
  static ThemeData _build(String fontFamily, Brightness brightness) {
    final t = AppTokens.of(brightness);
    final textTheme = buildTextTheme(fontFamily, brightness);
    final isDark = brightness == Brightness.dark;

    OutlineInputBorder fieldBorder(Color color, {double width = 1}) {
      return OutlineInputBorder(
        borderRadius: AppRadius.brXl,
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: t.background,
      extensions: <ThemeExtension<dynamic>>[t],
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: t.inflow,
        onPrimary: Colors.white,
        primaryContainer: t.accentTint,
        onPrimaryContainer: t.inflow,
        secondary: t.outflow,
        onSecondary: Colors.white,
        tertiary: t.portfolio,
        onTertiary: Colors.white,
        surface: t.surface,
        onSurface: t.textPrimary,
        surfaceContainerHighest: t.surfaceElevated,
        onSurfaceVariant: t.textSecondary,
        outline: t.border,
        outlineVariant: t.border,
        error: t.outflow,
        onError: Colors.white,
      ),
      textTheme: textTheme,
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,

      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: t.background,
        foregroundColor: t.textPrimary,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: textTheme.headlineMedium,
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(AppSize.buttonHeightLg),
          backgroundColor: t.inflow,
          foregroundColor: Colors.white,
          disabledBackgroundColor: t.border,
          disabledForegroundColor: t.textSecondary,
          textStyle: textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.brXl),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(AppSize.buttonHeightLg),
          foregroundColor: t.textPrimary,
          side: BorderSide(color: t.border),
          textStyle: textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.brXl),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: t.portfolio,
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.brMd),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: t.textPrimary,
          minimumSize: const Size.square(AppSize.minTapTarget),
          shape: const CircleBorder(),
        ),
      ),

      cardTheme: CardThemeData(
        color: t.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.brLg,
          side: BorderSide(color: t.border),
        ),
        shadowColor: t.cardShadow.color,
      ),

      dividerTheme: DividerThemeData(color: t.border, space: 1, thickness: 1),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: t.fieldFill,
        labelStyle: textTheme.bodyMedium?.copyWith(
          color: t.textSecondary,
          fontWeight: FontWeight.w600,
        ),
        floatingLabelStyle: textTheme.bodySmall?.copyWith(
          color: t.inflow,
          fontWeight: FontWeight.w600,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: t.textSecondary.withValues(alpha: isDark ? 0.95 : 0.9),
        ),
        helperStyle: textTheme.bodySmall?.copyWith(color: t.textSecondary),
        errorStyle: textTheme.bodySmall?.copyWith(color: t.outflow),
        border: fieldBorder(t.controlBorder),
        enabledBorder: fieldBorder(t.controlBorder),
        disabledBorder: fieldBorder(t.controlBorder.withValues(alpha: 0.5)),
        focusedBorder: fieldBorder(t.inflow, width: 2),
        errorBorder: fieldBorder(t.outflow),
        focusedErrorBorder: fieldBorder(t.outflow, width: 2),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: AppSpacing.md,
        ),
      ),

      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(borderRadius: AppRadius.brXl),
        iconColor: t.textPrimary,
        titleTextStyle: textTheme.titleSmall,
        subtitleTextStyle: textTheme.bodySmall?.copyWith(
          color: t.textSecondary,
        ),
      ),

      // ---- Component themes that were previously stock Material ----
      chipTheme: ChipThemeData(
        backgroundColor: t.surface,
        selectedColor: t.accentTint,
        disabledColor: t.border.withValues(alpha: 0.4),
        checkmarkColor: t.inflow,
        secondarySelectedColor: t.accentTint,
        surfaceTintColor: Colors.transparent,
        labelStyle: textTheme.labelLarge?.copyWith(color: t.textPrimary),
        secondaryLabelStyle: textTheme.labelLarge?.copyWith(color: t.inflow),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        side: BorderSide(color: t.controlBorder),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.brPill),
        elevation: 0,
        pressElevation: 0,
        showCheckmark: false,
      ),

      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            return states.contains(WidgetState.selected)
                ? t.inflow
                : Colors.transparent;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            return states.contains(WidgetState.selected)
                ? Colors.white
                : t.textSecondary;
          }),
          side: WidgetStatePropertyAll(BorderSide(color: t.border)),
          textStyle: WidgetStatePropertyAll(
            textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
          ),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: AppSpacing.md),
          ),
          minimumSize: const WidgetStatePropertyAll(
            Size(0, AppSize.buttonHeightSm),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: AppRadius.brMd),
          ),
          visualDensity: VisualDensity.compact,
        ),
      ),

      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? t.surfaceElevated : const Color(0xFF1E293B),
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w500,
        ),
        actionTextColor: t.inflow,
        elevation: 6,
        insetPadding: const EdgeInsets.all(AppSpacing.md),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.brMd),
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: t.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.brXxl,
          side: BorderSide(color: t.border),
        ),
        titleTextStyle: textTheme.headlineSmall,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: t.textSecondary,
        ),
        insetPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xl,
          vertical: AppSpacing.xl,
        ),
      ),

      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: t.surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: t.surface,
        elevation: 0,
        modalElevation: 0,
        showDragHandle: true,
        dragHandleColor: t.border,
        dragHandleSize: const Size(36, 4),
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.sheetTop),
      ),

      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) return t.border;
          return Colors.white;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return t.border.withValues(alpha: 0.4);
          }
          return states.contains(WidgetState.selected)
              ? t.inflow
              : t.textSecondary.withValues(alpha: 0.4);
        }),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),

      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? t.inflow
              : Colors.transparent;
        }),
        checkColor: const WidgetStatePropertyAll(Colors.white),
        side: BorderSide(color: t.border, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.brSm),
      ),

      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? t.inflow
              : t.textSecondary;
        }),
      ),

      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: t.inflow,
        linearTrackColor: t.border,
        circularTrackColor: Colors.transparent,
        linearMinHeight: 6,
        strokeCap: StrokeCap.round,
      ),

      tooltipTheme: TooltipThemeData(
        waitDuration: AppMotion.slow,
        decoration: BoxDecoration(
          color: isDark ? t.surfaceElevated : const Color(0xFF1E293B),
          borderRadius: AppRadius.brSm,
        ),
        textStyle: textTheme.bodySmall?.copyWith(color: Colors.white),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.xxs,
        ),
      ),

      navigationBarTheme: NavigationBarThemeData(
        height: 64,
        backgroundColor: t.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: t.accentTint,
        indicatorShape: RoundedRectangleBorder(borderRadius: AppRadius.brPill),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return textTheme.labelSmall?.copyWith(
            color: selected ? t.inflow : t.textSecondary,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          return IconThemeData(
            size: 22,
            color: states.contains(WidgetState.selected)
                ? t.inflow
                : t.textSecondary,
          );
        }),
      ),

      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: t.surface,
        selectedItemColor: t.inflow,
        unselectedItemColor: t.textSecondary,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),

      tabBarTheme: TabBarThemeData(
        labelColor: t.inflow,
        unselectedLabelColor: t.textSecondary,
        labelStyle: textTheme.titleSmall,
        unselectedLabelStyle: textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w500,
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        indicator: UnderlineTabIndicator(
          borderSide: BorderSide(color: t.inflow, width: 2.5),
          borderRadius: AppRadius.brPill,
        ),
      ),

      popupMenuTheme: PopupMenuThemeData(
        color: t.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.brMd,
          side: BorderSide(color: t.border),
        ),
        textStyle: textTheme.bodyMedium,
      ),

      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: t.inflow,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.brLg),
      ),

      sliderTheme: SliderThemeData(
        activeTrackColor: t.inflow,
        inactiveTrackColor: t.border,
        thumbColor: t.inflow,
        overlayColor: t.inflow.withValues(alpha: 0.12),
        trackHeight: 4,
      ),
    );
  }
}
