import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/constants/app_currencies.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _themeKey = 'theme_mode';
const _fontKey = 'font_family';
const _currencyKey = 'currency_code';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('SharedPreferences must be overridden in main()');
});

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

final fontFamilyProvider = NotifierProvider<FontFamilyNotifier, String>(
  FontFamilyNotifier.new,
);

final selectedCurrencyProvider =
    NotifierProvider<SelectedCurrencyNotifier, AppCurrency>(
      SelectedCurrencyNotifier.new,
    );

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final stored = prefs.getString(_themeKey);
    return switch (stored) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> setMode(ThemeMode mode) async {
    state = mode;
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(_themeKey, mode.name);
  }
}

class FontFamilyNotifier extends Notifier<String> {
  @override
  String build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return prefs.getString(_fontKey) ?? AppConstants.defaultFont;
  }

  Future<void> setFont(String family) async {
    if (!AppConstants.supportedFonts.contains(family)) return;
    state = family;
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(_fontKey, family);
  }
}

class SelectedCurrencyNotifier extends Notifier<AppCurrency> {
  @override
  AppCurrency build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final code = prefs.getString(_currencyKey) ?? AppCurrencies.defaultCode;
    return AppCurrencies.byCode(code);
  }

  Future<void> setCurrency(AppCurrency currency) async {
    state = currency;
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(_currencyKey, currency.code);
  }
}
