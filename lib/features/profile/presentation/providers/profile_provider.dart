import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mysphere/features/auth/presentation/providers/auth_provider.dart';
import 'package:mysphere/features/profile/data/storage_service.dart';
import 'package:mysphere/features/profile/domain/entities/user_profile.dart';
import 'package:mysphere/features/settings/presentation/providers/app_settings_providers.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _legacyProfileKey = 'user_profile';

String _profileKey(String uid) => 'user_profile_$uid';

final profileProvider = NotifierProvider<ProfileNotifier, UserProfile>(
  ProfileNotifier.new,
);

class ProfileNotifier extends Notifier<UserProfile> {
  String? _hydratedUid;

  @override
  UserProfile build() {
    final user = ref.watch(authStateProvider).valueOrNull;
    final prefs = ref.watch(sharedPreferencesProvider);

    if (user == null) {
      _hydratedUid = null;
      prefs.remove(_legacyProfileKey);
      return UserProfile.empty();
    }

    _migrateLegacyProfile(prefs, user);
    final local = _readLocal(prefs, user.uid);
    final initial = _mergeWithAuth(user, local);

    if (_hydratedUid != user.uid) {
      _hydratedUid = user.uid;
      Future.microtask(() => _hydrateFromCloud(user.uid));
    }

    return initial;
  }

  Future<bool> save({
    required String displayName,
    String? email,
    String? phone,
    String? bio,
    String? username,
    DateTime? dateOfBirth,
    bool updateUsername = false,
    bool updateDateOfBirth = false,
    bool clearDateOfBirth = false,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return false;

    final trimmedName = displayName.trim();
    if (trimmedName.isEmpty) return false;

    final cleanedUsername = username?.trim().replaceAll(RegExp(r'^@+'), '');

    final updated = state.copyWith(
      uid: user.uid,
      displayName: trimmedName,
      email: email?.trim(),
      phone: phone?.trim(),
      bio: bio?.trim(),
      username: updateUsername ? cleanedUsername : state.username,
      dateOfBirth: clearDateOfBirth
          ? null
          : (updateDateOfBirth ? dateOfBirth : state.dateOfBirth),
      clearEmail: email == null || email.trim().isEmpty,
      clearPhone: phone == null || phone.trim().isEmpty,
      clearBio: bio == null || bio.trim().isEmpty,
      clearUsername: updateUsername &&
          (cleanedUsername == null || cleanedUsername.isEmpty),
      clearDateOfBirth: clearDateOfBirth,
      createdAt: state.isSetup ? state.createdAt : DateTime.now(),
    );

    final ok = await _persist(updated, user.uid);
    if (!ok) return false;

    try {
      await ref
          .read(storageServiceProvider)
          .syncProfile(
            uid: user.uid,
            displayName: updated.displayName,
            email: updated.email,
            phone: updated.phone,
            bio: updated.bio,
            username: updated.username,
            dateOfBirth: updated.dateOfBirth,
          );
    } catch (_) {
      // Local save succeeded; cloud sync can retry later.
    }
    return true;
  }

  Future<bool> setAvatar(String sourcePath) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return false;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final dest = File('${dir.path}/profile_avatar_$uid.jpg');
      await File(sourcePath).copy(dest.path);

      String? remoteUrl;
      remoteUrl = await ref
          .read(storageServiceProvider)
          .uploadAvatar(uid: uid, localPath: dest.path);

      return _persist(
        state.copyWith(uid: uid, avatarPath: dest.path, avatarUrl: remoteUrl),
        uid,
      );
    } catch (_) {
      return false;
    }
  }

  Future<bool> removeAvatar() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final path = state.avatarPath;
    if (path != null) {
      try {
        final file = File(path);
        if (await file.exists()) await file.delete();
      } catch (_) {}
    }

    if (uid != null) {
      try {
        await ref.read(storageServiceProvider).deleteAvatar(uid);
      } catch (_) {}
    }

    if (uid == null) return false;
    return _persist(state.copyWith(uid: uid, clearAvatar: true), uid);
  }

  Future<void> _hydrateFromCloud(String uid) async {
    try {
      final data = await ref.read(storageServiceProvider).fetchUserDoc(uid);
      final user = FirebaseAuth.instance.currentUser;
      if (user == null || user.uid != uid) return;

      final remoteName = (data?['displayName'] as String?)?.trim() ?? '';
      final remoteBio = (data?['bio'] as String?)?.trim();
      final remotePhone = (data?['phone'] as String?)?.trim();
      final remoteAvatar = (data?['avatarUrl'] as String?)?.trim();
      final remoteUsername = (data?['username'] as String?)?.trim();
      final remoteDob = DateTime.tryParse(
        data?['dateOfBirth'] as String? ?? '',
      );
      final authName = (user.displayName ?? '').trim();

      final updated = _mergeWithAuth(user, state).copyWith(
        uid: uid,
        displayName: remoteName.isNotEmpty
            ? remoteName
            : (state.displayName.isNotEmpty ? state.displayName : authName),
        phone: (user.phoneNumber != null && user.phoneNumber!.trim().isNotEmpty)
            ? user.phoneNumber
            : (remotePhone != null && remotePhone.isNotEmpty
                  ? remotePhone
                  : state.phone),
        bio: remoteBio != null && remoteBio.isNotEmpty ? remoteBio : state.bio,
        username: remoteUsername != null && remoteUsername.isNotEmpty
            ? remoteUsername
            : state.username,
        dateOfBirth: remoteDob ?? state.dateOfBirth,
        avatarUrl: remoteAvatar != null && remoteAvatar.isNotEmpty
            ? remoteAvatar
            : (user.photoURL ?? state.avatarUrl),
      );

      if (_sameProfile(updated, state)) return;
      await _persist(updated, uid);
    } catch (_) {}
  }

  Future<bool> _persist(UserProfile profile, String uid) async {
    final keyed = profile.copyWith(uid: uid);
    final prefs = ref.read(sharedPreferencesProvider);
    final ok = await prefs.setString(
      _profileKey(uid),
      jsonEncode(keyed.toJson()),
    );
    if (ok) state = keyed;
    return ok;
  }

  UserProfile _readLocal(SharedPreferences prefs, String uid) {
    final raw = prefs.getString(_profileKey(uid));
    if (raw == null || raw.isEmpty) return UserProfile.empty();
    try {
      final profile = UserProfile.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
      if (profile.uid != null && profile.uid != uid) {
        return UserProfile.empty();
      }
      return profile.copyWith(uid: uid);
    } catch (_) {
      return UserProfile.empty();
    }
  }

  UserProfile _mergeWithAuth(User user, UserProfile local) {
    final authName = (user.displayName ?? '').trim();
    final localName = local.displayName.trim();
    return local.copyWith(
      uid: user.uid,
      displayName: localName.isNotEmpty ? localName : authName,
      email: user.email ?? local.email,
      phone: user.phoneNumber ?? local.phone,
      avatarUrl: local.avatarUrl ?? user.photoURL,
      createdAt: local.isSetup
          ? local.createdAt
          : (user.metadata.creationTime ?? DateTime.now()),
    );
  }

  void _migrateLegacyProfile(SharedPreferences prefs, User user) {
    final raw = prefs.getString(_legacyProfileKey);
    if (raw == null) return;

    final uidKey = _profileKey(user.uid);
    try {
      final json = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      final cachedEmail = (json['email'] as String?)?.trim().toLowerCase();
      final currentEmail = user.email?.trim().toLowerCase();
      final belongsToCurrentUser =
          cachedEmail != null &&
          cachedEmail.isNotEmpty &&
          cachedEmail == currentEmail;
      if (belongsToCurrentUser && (prefs.getString(uidKey) ?? '').isEmpty) {
        json['uid'] = user.uid;
        prefs.setString(uidKey, jsonEncode(json));
      }
    } catch (_) {}
    prefs.remove(_legacyProfileKey);
  }

  bool _sameProfile(UserProfile a, UserProfile b) {
    return a.uid == b.uid &&
        a.displayName == b.displayName &&
        a.email == b.email &&
        a.phone == b.phone &&
        a.bio == b.bio &&
        a.username == b.username &&
        a.dateOfBirth == b.dateOfBirth &&
        a.avatarPath == b.avatarPath &&
        a.avatarUrl == b.avatarUrl;
  }
}
