import 'package:flutter_test/flutter_test.dart';
import 'package:mysphere/features/modules/domain/app_feature_module.dart';
import 'package:mysphere/features/modules/presentation/providers/feature_modules_provider.dart';
import 'package:mysphere/features/profile/domain/entities/user_profile.dart';

void main() {
  test('default modules are lend only (paths A+B)', () {
    final defaults = defaultEnabledModules();
    expect(defaults, {AppFeatureModule.lend});
    expect(defaults.contains(AppFeatureModule.creditCards), isFalse);
  });

  test('profileCompletionPercent weighs fields and setup prefs', () {
    final empty = UserProfile.empty();
    expect(
      profileCompletionPercent(
        profile: empty,
        modulesConfigured: false,
        incomeCadenceSet: false,
      ),
      0,
    );

    final named = empty.copyWith(displayName: 'Altaf');
    final withSetup = profileCompletionPercent(
      profile: named,
      modulesConfigured: true,
      incomeCadenceSet: true,
    );
    expect(withSetup, greaterThan(named.fieldCompletionPercent ~/ 2));
    expect(withSetup, lessThanOrEqualTo(100));
  });
}
