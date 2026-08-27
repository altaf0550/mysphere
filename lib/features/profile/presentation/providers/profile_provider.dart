import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mysphere/features/auth/presentation/providers/auth_provider.dart';
import 'package:mysphere/features/profile/data/storage_service.dart';
import 'package:mysphere/features/profile/domain/entities/user_profile.dart';
import 'package:mysphere/features/settings/presentation/providers/app_settings_providers.dart';
import 'package:path_provider/path_provider.dart';

const _profileKey = 'user_profile';

final profileProvider =
    NotifierProvider<ProfileNotifier, UserProfile>(ProfileNotifier.new);

class ProfileNotifier extends Notifier<UserProfile> {
  @override
  UserProfile build() {
    ref.watch(authStateProvider);
    final prefs = ref.watch(sharedPreferencesProvider);
    final raw = prefs.getString(_profileKey);
    UserProfile local = UserProfile.empty();
    if (raw != null && raw.isNotEmpty) {
      try {
        local = UserProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {}
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return local;

    return local.copyWith(
      displayName: local.displayName.isNotEmpty
          ? local.displayName
          : (user.displayName ?? ''),
      email: user.email ?? local.email,
      phone: user.phoneNumber ?? local.phone,
      avatarUrl: local.avatarUrl ?? user.photoURL,
      createdAt: local.isSetup
          ? local.createdAt
          : (user.metadata.creationTime ?? DateTime.now()),
    );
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

    final ok = await _persist(updated);
    if (!ok) return false;

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      try {
        await ref.read(storageServiceProvider).syncProfile(
              uid: uid,
              displayName: updated.displayName,
              email: updated.email,
              phone: updated.phone,
              bio: updated.bio,
            );
      } catch (_) {
        // Local save succeeded; cloud sync can retry later.
      }
    }
    return true;
  }

  Future<bool> setAvatar(String sourcePath) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final dest = File('${dir.path}/profile_avatar.jpg');
      await File(sourcePath).copy(dest.path);

      String? remoteUrl;
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        remoteUrl = await ref.read(storageServiceProvider).uploadAvatar(
              uid: uid,
              localPath: dest.path,
            );
      }

      return _persist(
        state.copyWith(
          avatarPath: dest.path,
          avatarUrl: remoteUrl,
        ),
      );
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

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      try {
        await ref.read(storageServiceProvider).deleteAvatar(uid);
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
