import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final storageServiceProvider = Provider<StorageService>((ref) {
  return StorageService();
});

class StorageService {
  final _storage = FirebaseStorage.instance;
  final _firestore = FirebaseFirestore.instance;

  Future<String?> uploadAvatar({
    required String uid,
    required String localPath,
  }) async {
    final file = File(localPath);
    if (!await file.exists()) return null;

    final ref = _storage.ref().child('users/$uid/avatar.jpg');
    await ref.putFile(file, SettableMetadata(contentType: 'image/jpeg'));
    final url = await ref.getDownloadURL();
    await _firestore.collection('users').doc(uid).set({
      'avatarUrl': url,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await FirebaseAuth.instance.currentUser?.updatePhotoURL(url);
    return url;
  }

  Future<void> deleteAvatar(String uid) async {
    try {
      await _storage.ref().child('users/$uid/avatar.jpg').delete();
    } catch (_) {}
    await _firestore.collection('users').doc(uid).set({
      'avatarUrl': null,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await FirebaseAuth.instance.currentUser?.updatePhotoURL(null);
  }

  Future<Map<String, dynamic>?> fetchUserDoc(String uid) async {
    final snap = await _firestore.collection('users').doc(uid).get();
    return snap.data();
  }

  Future<void> syncProfile({
    required String uid,
    required String displayName,
    String? email,
    String? phone,
    String? bio,
    String? username,
    DateTime? dateOfBirth,
  }) async {
    await _firestore.collection('users').doc(uid).set({
      'displayName': displayName,
      'email': email,
      'phone': phone,
      'bio': bio,
      'username': username,
      if (dateOfBirth != null) 'dateOfBirth': dateOfBirth.toIso8601String(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await user.updateDisplayName(displayName);
    }
  }
}
