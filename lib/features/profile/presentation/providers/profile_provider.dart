import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mysphere/features/profile/domain/entities/user_profile.dart';
import 'package:mysphere/features/settings/presentation/providers/app_settings_providers.dart';
import 'package:path_provider/path_provider.dart';

const _profileKey = 'user_profile';

final profileProvider =
    NotifierProvider<ProfileNotifier, UserProfile>(ProfileNotifier.new);

class ProfileNotifier extends Notifier<UserProfile> {
  @override
  UserProfile build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final raw = prefs.getString(_profileKey);
    if (raw == null || raw.isEmpty) return UserProfile.empty();
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return UserProfile.fromJson(map);
    } catch (_) {
      return UserProfile.empty();
    }
  }

  Future<bool> save({
    required String displayName,
    String? email,
    String? phone,
    String? bio,
  }) async {
    final trimmedName = displayName.trim();
    if (trimmedName.isEmpty) return false;

    final updated = state.copyWith(
      displayName: trimmedName,
      email: email?.trim(),
      phone: phone?.trim(),
      bio: bio?.trim(),
      clearEmail: email == null || email.trim().isEmpty,
      clearPhone: phone == null || phone.trim().isEmpty,
      clearBio: bio == null || bio.trim().isEmpty,
      createdAt: state.isSetup ? state.createdAt : DateTime.now(),
    );

    return _persist(updated);
  }

  Future<bool> setAvatar(String sourcePath) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final dest = File('${dir.path}/profile_avatar.jpg');
      await File(sourcePath).copy(dest.path);
      return _persist(state.copyWith(avatarPath: dest.path));
    } catch (_) {
      return false;
    }
  }

  Future<bool> removeAvatar() async {
    final path = state.avatarPath;
    if (path != null) {
      try {
        final file = File(path);
        if (await file.exists()) await file.delete();
      } catch (_) {}
    }
    return _persist(state.copyWith(clearAvatar: true));
  }

  Future<bool> _persist(UserProfile profile) async {
    final prefs = ref.read(sharedPreferencesProvider);
    final ok = await prefs.setString(_profileKey, jsonEncode(profile.toJson()));
    if (ok) state = profile;
    return ok;
  }
}
