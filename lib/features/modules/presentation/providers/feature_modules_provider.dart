import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mysphere/features/modules/domain/app_feature_module.dart';
import 'package:mysphere/features/profile/domain/entities/user_profile.dart';
import 'package:mysphere/features/profile/presentation/providers/profile_provider.dart';
import 'package:mysphere/features/settings/presentation/providers/app_settings_providers.dart';

const _modulesKey = 'feature_modules_v1';
const _modulesConfiguredKey = 'feature_modules_configured_v1';
const _incomeCadenceKey = 'income_cadence_v1';
const _incomeCadenceConfiguredKey = 'income_cadence_configured_v1';
const _localeKey = 'app_locale_v1';

Set<AppFeatureModule> defaultEnabledModules() => {
  for (final m in AppFeatureModule.values)
    if (m.defaultEnabled) m,
};

/// Enabled optional modules. Income & expense is always available.
final enabledModulesProvider =
    NotifierProvider<EnabledModulesNotifier, Set<AppFeatureModule>>(
      EnabledModulesNotifier.new,
    );

final modulesConfiguredProvider =
    NotifierProvider<ModulesConfiguredNotifier, bool>(
      ModulesConfiguredNotifier.new,
    );

final incomeCadenceProvider =
    NotifierProvider<IncomeCadenceNotifier, IncomeCadence>(
      IncomeCadenceNotifier.new,
    );

final incomeCadenceConfiguredProvider =
    NotifierProvider<IncomeCadenceConfiguredNotifier, bool>(
      IncomeCadenceConfiguredNotifier.new,
    );

final appLocaleProvider = NotifierProvider<AppLocaleNotifier, AppLocaleOption>(
  AppLocaleNotifier.new,
);

final profileCompletionProvider = Provider<int>((ref) {
  final profile = ref.watch(profileProvider);
  return profileCompletionPercent(
    profile: profile,
    modulesConfigured: ref.watch(modulesConfiguredProvider),
    incomeCadenceSet: ref.watch(incomeCadenceConfiguredProvider),
  );
});

bool isModuleEnabled(Set<AppFeatureModule> enabled, AppFeatureModule module) =>
    enabled.contains(module);

class EnabledModulesNotifier extends Notifier<Set<AppFeatureModule>> {
  @override
  Set<AppFeatureModule> build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final raw = prefs.getStringList(_modulesKey);
    // Missing key = existing installs before module pick. Keep full surface so
    // we do not hide cards/investments until the user customises.
    if (raw == null) return {...AppFeatureModule.values};
    final parsed = <AppFeatureModule>{};
    for (final id in raw) {
      for (final m in AppFeatureModule.values) {
        if (m.id == id) parsed.add(m);
      }
    }
    return parsed;
  }

  Future<void> setEnabled(AppFeatureModule module, bool enabled) async {
    final next = {...state};
    if (enabled) {
      next.add(module);
    } else {
      next.remove(module);
    }
    state = next;
    await _persist(next);
    await ref.read(modulesConfiguredProvider.notifier).markConfigured();
  }

  Future<void> replaceAll(Set<AppFeatureModule> modules) async {
    state = {...modules};
    await _persist(state);
    await ref.read(modulesConfiguredProvider.notifier).markConfigured();
  }

  Future<void> _persist(Set<AppFeatureModule> modules) async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setStringList(
      _modulesKey,
      modules.map((m) => m.id).toList()..sort(),
    );
  }
}

class ModulesConfiguredNotifier extends Notifier<bool> {
  @override
  bool build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return prefs.getBool(_modulesConfiguredKey) ?? false;
  }

  Future<void> markConfigured() async {
    state = true;
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setBool(_modulesConfiguredKey, true);
  }
}

class IncomeCadenceNotifier extends Notifier<IncomeCadence> {
  @override
  IncomeCadence build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final raw = prefs.getString(_incomeCadenceKey);
    for (final c in IncomeCadence.values) {
      if (c.name == raw) return c;
    }
    return IncomeCadence.monthly;
  }

  Future<void> setCadence(IncomeCadence cadence) async {
    state = cadence;
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(_incomeCadenceKey, cadence.name);
    await ref.read(incomeCadenceConfiguredProvider.notifier).markConfigured();
  }
}

class IncomeCadenceConfiguredNotifier extends Notifier<bool> {
  @override
  bool build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return prefs.getBool(_incomeCadenceConfiguredKey) ?? false;
  }

  Future<void> markConfigured() async {
    state = true;
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setBool(_incomeCadenceConfiguredKey, true);
  }
}

class AppLocaleNotifier extends Notifier<AppLocaleOption> {
  @override
  AppLocaleOption build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return AppLocaleOption.byCode(prefs.getString(_localeKey));
  }

  Future<void> setLocale(AppLocaleOption option) async {
    state = option;
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(_localeKey, option.code);
  }
}

/// Convenience watches for UI gating.
final moduleLendEnabledProvider = Provider<bool>(
  (ref) => isModuleEnabled(
    ref.watch(enabledModulesProvider),
    AppFeatureModule.lend,
  ),
);

final moduleCardsEnabledProvider = Provider<bool>(
  (ref) => isModuleEnabled(
    ref.watch(enabledModulesProvider),
    AppFeatureModule.creditCards,
  ),
);

final moduleEmiEnabledProvider = Provider<bool>(
  (ref) => isModuleEnabled(
    ref.watch(enabledModulesProvider),
    AppFeatureModule.emiFinance,
  ),
);

final moduleBudgetsEnabledProvider = Provider<bool>(
  (ref) => isModuleEnabled(
    ref.watch(enabledModulesProvider),
    AppFeatureModule.salaryBudgets,
  ),
);

final moduleInvestmentsEnabledProvider = Provider<bool>(
  (ref) => isModuleEnabled(
    ref.watch(enabledModulesProvider),
    AppFeatureModule.investments,
  ),
);

final moduleGoalsEnabledProvider = Provider<bool>(
  (ref) => isModuleEnabled(
    ref.watch(enabledModulesProvider),
    AppFeatureModule.goals,
  ),
);

final moduleRecurringEnabledProvider = Provider<bool>(
  (ref) => isModuleEnabled(
    ref.watch(enabledModulesProvider),
    AppFeatureModule.recurring,
  ),
);

final moduleReportsEnabledProvider = Provider<bool>(
  (ref) => isModuleEnabled(
    ref.watch(enabledModulesProvider),
    AppFeatureModule.reportsComingUp,
  ),
);
