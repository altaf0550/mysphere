import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

final firebaseAuthProvider = Provider<FirebaseAuth>((ref) {
  return FirebaseAuth.instance;
});

final authStateProvider = StreamProvider<User?>((ref) {
  // userChanges also emits after link/unlink/reload (authStateChanges does not).
  return ref.watch(firebaseAuthProvider).userChanges();
});

final currentUserProvider = Provider<User?>((ref) {
  return ref.watch(authStateProvider).valueOrNull;
});

final authControllerProvider = Provider<AuthController>((ref) {
  return AuthController(ref.watch(firebaseAuthProvider));
});

/// True when user needs onboarding (first Google sign-in with no Firestore doc)
final needsOnboardingProvider = StateProvider<bool>((ref) => false);

enum EmailAccountType { googleOnly, emailPassword, notFound, ambiguous }

/// Null means the person dismissed the Google sheet. Anything else is a real
/// rejection and must be shown. GIDSignIn maps some OAuth errors (access_denied)
/// onto [GoogleSignInExceptionCode.canceled] but keeps the server text.
String? googleSignInErrorMessage(GoogleSignInException error) {
  if (error.code == GoogleSignInExceptionCode.canceled &&
      _googleCancelIsUserDismiss(error.description)) {
    return null;
  }
  final detail = (error.description ?? '').trim();
  final reason = detail.isEmpty ? error.code.name : detail;
  return 'Google sign-in failed: $reason';
}

bool _googleCancelIsUserDismiss(String? description) {
  final text = (description ?? '').trim().toLowerCase();
  if (text.isEmpty) return true;
  return text.contains('user canceled') ||
      text.contains('user cancelled') ||
      text.contains('canceled by user') ||
      text.contains('cancelled by user');
}

class EmailLookupResult {
  const EmailLookupResult({required this.type, required this.providers});

  final EmailAccountType type;
  final List<String> providers;
}

class AuthController {
  AuthController(this._auth);

  final FirebaseAuth _auth;

  User? get currentUser => _auth.currentUser;

  bool get isGoogleOnly {
    final user = _auth.currentUser;
    if (user == null) return false;
    return user.providerData.every((p) => p.providerId == 'google.com');
  }

  List<String> get providerIds {
    return _auth.currentUser?.providerData.map((p) => p.providerId).toList() ??
        [];
  }

  Future<EmailLookupResult> lookupEmail(String email) async {
    try {
      final key = _emailKey(email);
      final snap = await FirebaseFirestore.instance
          .collection('auth_emails')
          .doc(key)
          .get();

      if (!snap.exists) {
        return const EmailLookupResult(
          type: EmailAccountType.notFound,
          providers: [],
        );
      }

      final providers = List<String>.from(
        snap.data()?['providers'] as List? ?? [],
      );
      if (providers.isEmpty) {
        return const EmailLookupResult(
          type: EmailAccountType.ambiguous,
          providers: [],
        );
      }

      final hasGoogle = providers.contains('google.com');
      final hasPassword = providers.contains('password');
      if (hasGoogle && !hasPassword) {
        return EmailLookupResult(
          type: EmailAccountType.googleOnly,
          providers: providers,
        );
      }
      if (hasPassword) {
        return EmailLookupResult(
          type: EmailAccountType.emailPassword,
          providers: providers,
        );
      }
      return EmailLookupResult(
        type: EmailAccountType.ambiguous,
        providers: providers,
      );
    } catch (_) {
      return const EmailLookupResult(
        type: EmailAccountType.ambiguous,
        providers: [],
      );
    }
  }

  Future<void> _indexAuthEmail(String? email, String provider) async {
    if (email == null || email.trim().isEmpty) return;
    if (_auth.currentUser == null) return;
    final normalized = email.trim().toLowerCase();
    try {
      await FirebaseFirestore.instance
          .collection('auth_emails')
          .doc(_emailKey(normalized))
          .set({
            'email': normalized,
            'uid': _auth.currentUser!.uid,
            'providers': FieldValue.arrayUnion([provider]),
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
    } catch (e, st) {
      // Indexing must not block sign-in / home load.
      await FirebaseCrashlytics.instance.recordError(e, st);
    }
  }

  Future<void> _indexAuthPhone(String? phone) async {
    if (phone == null || phone.trim().isEmpty) return;
    final user = _auth.currentUser;
    if (user == null) return;
    final normalized = _normalizePhone(phone);
    if (normalized == null) return;
    try {
      await FirebaseFirestore.instance
          .collection('auth_phones')
          .doc(_phoneKey(normalized))
          .set({
            'phone': normalized,
            'uid': user.uid,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
    } catch (e, st) {
      await FirebaseCrashlytics.instance.recordError(e, st);
    }
  }

  String _emailKey(String email) {
    return email.trim().toLowerCase().replaceAll('@', '_at_');
  }

  String _phoneKey(String phone) => phone.replaceAll('+', '');

  String? _normalizePhone(String phone) {
    final cleaned = phone.trim().replaceAll(RegExp(r'[\s\-\(\)]'), '');
    if (!RegExp(r'^\+\d{8,15}$').hasMatch(cleaned)) return null;
    return cleaned;
  }

  bool get hasEmailProvider {
    final user = _auth.currentUser;
    if (user == null) return false;
    if ((user.email ?? '').isNotEmpty) return true;
    return user.providerData.any(
      (p) => p.providerId == 'password' || p.providerId == 'google.com',
    );
  }

  bool get hasPhoneProvider {
    final user = _auth.currentUser;
    if (user == null) return false;
    if ((user.phoneNumber ?? '').isNotEmpty) return true;
    return user.providerData.any((p) => p.providerId == 'phone');
  }

  String? get linkedEmail => _auth.currentUser?.email;

  String? get linkedPhone {
    final user = _auth.currentUser;
    if (user == null) return null;
    if ((user.phoneNumber ?? '').isNotEmpty) return user.phoneNumber;
    for (final p in user.providerData) {
      if (p.providerId == 'phone' && (p.phoneNumber ?? '').isNotEmpty) {
        return p.phoneNumber;
      }
    }
    return null;
  }

  Future<String?> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await _prepareCloudSession(cred.user, method: 'email');
      await _indexAuthEmail(cred.user?.email, 'password');
      return null;
    } on FirebaseAuthException catch (e) {
      return _messageFor(e);
    } catch (e, st) {
      await FirebaseCrashlytics.instance.recordError(e, st);
      return 'Sign in failed. Please try again.';
    }
  }

  /// Returns (error, verificationId). verificationId is set when OTP is sent.
  Future<(String?, String?)> sendPhoneOtp(String phone) async {
    try {
      String? verificationIdResult;
      String? errorMessage;
      final completer = Completer<void>();

      await _auth.verifyPhoneNumber(
        phoneNumber: phone.trim(),
        timeout: const Duration(seconds: 60),
        verificationCompleted: (credential) async {
          final cred = await _auth.signInWithCredential(credential);
          await _prepareCloudSession(cred.user, method: 'phone');
          await _indexAuthPhone(cred.user?.phoneNumber);
          if (!completer.isCompleted) completer.complete();
        },
        verificationFailed: (e) {
          errorMessage = _messageForPhone(e);
          if (!completer.isCompleted) completer.complete();
        },
        codeSent: (id, _) {
          verificationIdResult = id;
          if (!completer.isCompleted) completer.complete();
        },
        codeAutoRetrievalTimeout: (_) {
          if (!completer.isCompleted) completer.complete();
        },
      );

      await completer.future;

      if (errorMessage != null) return (errorMessage, null);
      if (_auth.currentUser != null) return (null, null);
      if (verificationIdResult == null) {
        return ('Could not send OTP. Try again.', null);
      }
      return (null, verificationIdResult);
    } on FirebaseAuthException catch (e) {
      return (_messageForPhone(e), null);
    } catch (e, st) {
      await FirebaseCrashlytics.instance.recordError(e, st);
      return ('Phone sign-in failed. Please try again.', null);
    }
  }

  /// Send OTP for linking a phone to the currently signed-in account.
  /// Does not sign into a different account on auto-verification.
  Future<(String?, String?)> sendLinkPhoneOtp(String phone) async {
    final user = _auth.currentUser;
    if (user == null) return ('Sign in first to add a phone number.', null);

    final normalized = _normalizePhone(phone);
    if (normalized == null) {
      return ('Enter a valid mobile number with country code.', null);
    }

    try {
      String? verificationIdResult;
      String? errorMessage;
      final completer = Completer<void>();

      await _auth.verifyPhoneNumber(
        phoneNumber: normalized,
        timeout: const Duration(seconds: 60),
        verificationCompleted: (credential) async {
          try {
            await user.linkWithCredential(credential);
            await user.reload();
            final refreshed = _auth.currentUser ?? user;
            await _syncLinkedContact(refreshed);
            await _indexAuthPhone(refreshed.phoneNumber ?? normalized);
          } on FirebaseAuthException catch (e) {
            errorMessage = _messageForLink(e);
          } catch (e, st) {
            await FirebaseCrashlytics.instance.recordError(e, st);
            errorMessage = 'Could not link phone. Please try again.';
          }
          if (!completer.isCompleted) completer.complete();
        },
        verificationFailed: (e) {
          errorMessage = _messageForPhone(e);
          if (!completer.isCompleted) completer.complete();
        },
        codeSent: (id, _) {
          verificationIdResult = id;
          if (!completer.isCompleted) completer.complete();
        },
        codeAutoRetrievalTimeout: (_) {
          if (!completer.isCompleted) completer.complete();
        },
      );

      await completer.future;

      if (errorMessage != null) return (errorMessage, null);
      // Auto-linked already.
      if (hasPhoneProvider && verificationIdResult == null) {
        return (null, null);
      }
      if (verificationIdResult == null) {
        return ('Could not send OTP. Try again.', null);
      }
      return (null, verificationIdResult);
    } on FirebaseAuthException catch (e) {
      return (_messageForPhone(e), null);
    } catch (e, st) {
      await FirebaseCrashlytics.instance.recordError(e, st);
      return ('Could not send OTP. Please try again.', null);
    }
  }

  Future<String?> confirmLinkPhoneOtp({
    required String verificationId,
    required String smsCode,
    required String phone,
  }) async {
    final user = _auth.currentUser;
    if (user == null) return 'Sign in first to add a phone number.';

    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode.trim(),
      );
      await user.linkWithCredential(credential);
      await user.reload();
      final refreshed = _auth.currentUser ?? user;
      await _syncLinkedContact(refreshed);
      await _indexAuthPhone(refreshed.phoneNumber ?? phone);
      return null;
    } on FirebaseAuthException catch (e) {
      return _messageForLink(e);
    } catch (e, st) {
      await FirebaseCrashlytics.instance.recordError(e, st);
      return 'Could not verify and link phone. Please try again.';
    }
  }

  /// Link email + password to a phone/Google account.
  Future<String?> linkEmailPassword({
    required String email,
    required String password,
  }) async {
    final user = _auth.currentUser;
    if (user == null) return 'Sign in first to add an email.';

    final normalized = email.trim().toLowerCase();
    if (!normalized.contains('@')) return 'Enter a valid email address.';
    if (password.length < 6) return 'Password must be at least 6 characters.';

    try {
      final credential = EmailAuthProvider.credential(
        email: normalized,
        password: password,
      );
      await user.linkWithCredential(credential);
      await user.reload();
      final refreshed = _auth.currentUser ?? user;
      try {
        await refreshed.sendEmailVerification();
      } catch (_) {}
      await _syncLinkedContact(refreshed);
      await _indexAuthEmail(normalized, 'password');
      return null;
    } on FirebaseAuthException catch (e) {
      return _messageForLink(e);
    } catch (e, st) {
      await FirebaseCrashlytics.instance.recordError(e, st);
      return 'Could not link email. Please try again.';
    }
  }

  Future<String?> resendEmailVerification() async {
    final user = _auth.currentUser;
    if (user == null) return 'Sign in first.';
    if ((user.email ?? '').isEmpty) return 'No email on this account yet.';
    try {
      await user.sendEmailVerification();
      return null;
    } on FirebaseAuthException catch (e) {
      return _messageFor(e);
    } catch (_) {
      return 'Could not send verification email.';
    }
  }

  Future<void> _syncLinkedContact(User user) async {
    await user.getIdToken(true);
    final doc = FirebaseFirestore.instance.collection('users').doc(user.uid);
    await doc.set({
      if ((user.email ?? '').isNotEmpty) 'email': user.email,
      if ((user.phoneNumber ?? '').isNotEmpty) 'phone': user.phoneNumber,
      'displayName': user.displayName ?? '',
      'avatarUrl': user.photoURL,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<String?> verifyPhoneOtp({
    required String verificationId,
    required String smsCode,
  }) async {
    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode.trim(),
      );
      final cred = await _auth.signInWithCredential(credential);
      await _prepareCloudSession(cred.user, method: 'phone');
      await _indexAuthPhone(cred.user?.phoneNumber);
      return null;
    } on FirebaseAuthException catch (e) {
      return _messageForPhone(e);
    } catch (e, st) {
      await FirebaseCrashlytics.instance.recordError(e, st);
      return 'OTP verification failed. Please try again.';
    }
  }

  Future<String?> registerWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await cred.user?.updateDisplayName(name.trim());
      // Prefer currentUser after profile updates; refresh token before Firestore.
      final user = _auth.currentUser ?? cred.user;
      await _prepareCloudSession(user, method: 'email');
      await _indexAuthEmail(email, 'password');
      await FirebaseAnalytics.instance.logSignUp(signUpMethod: 'email');
      return null;
    } on FirebaseAuthException catch (e) {
      return _messageFor(e);
    } catch (e, st) {
      await FirebaseCrashlytics.instance.recordError(e, st);
      return 'Registration failed. Please try again.';
    }
  }

  /// Returns (error, isNewUser). error == null means success.
  Future<(String?, bool)> signInWithGoogleDetailed() async {
    try {
      if (kIsWeb) {
        final provider = GoogleAuthProvider();
        final cred = await _auth.signInWithPopup(provider);
        final isNew = cred.additionalUserInfo?.isNewUser ?? false;
        await _prepareCloudSession(cred.user, method: 'google');
        await _indexAuthEmail(cred.user?.email, 'google.com');
        return (null, isNew);
      }

      final googleUser = await GoogleSignIn.instance.authenticate();
      final idToken = googleUser.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        return (
          'Google sign-in failed: no ID token. The OAuth client for com.mpaise.mpaise did not return one.',
          false,
        );
      }
      final credential = GoogleAuthProvider.credential(idToken: idToken);
      final cred = await _auth.signInWithCredential(credential);
      final isNew = cred.additionalUserInfo?.isNewUser ?? false;
      await _prepareCloudSession(cred.user, method: 'google');
      await _indexAuthEmail(cred.user?.email, 'google.com');

      return (null, isNew);
    } on GoogleSignInException catch (e) {
      final message = googleSignInErrorMessage(e);
      if (message == null) return (null, false);
      return (message, false);
    } on FirebaseAuthException catch (e) {
      return (_googleFirebaseMessage(e), false);
    } catch (e, st) {
      await FirebaseCrashlytics.instance.recordError(e, st);
      return ('Google sign-in failed: $e', false);
    }
  }

  Future<String?> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return null;
    } on FirebaseAuthException catch (e) {
      return _messageFor(e);
    } catch (_) {
      return 'Could not send reset email.';
    }
  }

  Future<void> signOut() async {
    try {
      if (!kIsWeb) {
        await GoogleSignIn.instance.signOut();
      }
    } catch (_) {}
    await _auth.signOut();
    await FirebaseCrashlytics.instance.setUserIdentifier('');
    await FirebaseAnalytics.instance.setUserId(id: null);
  }

  /// Refresh auth token + ensure `users/{uid}` exists before any Firestore use.
  Future<void> _prepareCloudSession(
    User? user, {
    required String method,
  }) async {
    if (user == null) return;
    await user.getIdToken(true);
    await FirebaseCrashlytics.instance.setUserIdentifier(user.uid);
    await FirebaseAnalytics.instance.setUserId(id: user.uid);
    await FirebaseAnalytics.instance.logLogin(loginMethod: method);
    await _ensureUserDoc(user);
  }

  Future<void> _ensureUserDoc(User user) async {
    final doc = FirebaseFirestore.instance.collection('users').doc(user.uid);
    try {
      final snap = await doc.get();
      if (snap.exists) {
        await doc.set({
          'email': user.email,
          'phone': user.phoneNumber,
          'displayName': user.displayName ?? snap.data()?['displayName'] ?? '',
          'avatarUrl': user.photoURL ?? snap.data()?['avatarUrl'],
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        return;
      }
      await doc.set({
        'displayName': user.displayName ?? '',
        'email': user.email,
        'phone': user.phoneNumber,
        'avatarUrl': user.photoURL,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e, st) {
      await FirebaseCrashlytics.instance.recordError(e, st);
      rethrow;
    }
  }

  String _messageForLink(FirebaseAuthException e) {
    return switch (e.code) {
      'credential-already-in-use' ||
      'email-already-in-use' ||
      'provider-already-linked' ||
      'account-exists-with-different-credential' =>
        'This email/phone is already used by another mpaise account.\n\n'
            'Sign into that account, or keep using this one. '
            'To merge money data from both accounts, contact support with both login details.',
      'requires-recent-login' =>
        'For security, sign out and sign back in, then try linking again.',
      'invalid-verification-code' => 'The OTP you entered is incorrect.',
      'session-expired' => 'OTP expired. Request a new code and try again.',
      'weak-password' => 'Password must be at least 6 characters.',
      'invalid-email' => 'Enter a valid email address.',
      _ =>
        _messageForPhone(e).contains('(${e.code})') ||
                e.code.contains('phone') ||
                e.code.contains('verification')
            ? _messageForPhone(e)
            : _messageFor(e),
    };
  }

  String _messageForPhone(FirebaseAuthException e) {
    final raw = (e.message ?? '').toLowerCase();
    if (raw.contains('region enabled') ||
        raw.contains('sms unable to be sent')) {
      return 'Phone SMS for this country is blocked in Firebase.\n\n'
          'Fix in Firebase Console → Authentication → Settings → SMS region policy:\n'
          '1. Choose Allow (allowlist)\n'
          '2. Add India (IN) / +91\n'
          '3. Save, wait ~1 minute, retry\n\n'
          'Also ensure the project is on Blaze if you need real SMS '
          '(test numbers still need the region allowed).';
    }

    return switch (e.code) {
      'operation-not-allowed' =>
        'Phone sign-in was blocked by Firebase.\n\n'
            'Most common cause for India numbers:\n'
            'Authentication → Settings → SMS region policy → allow India (IN).\n\n'
            'Also confirm Phone provider is Enabled, and Android SHA-1/SHA-256 are added.',
      'invalid-phone-number' =>
        'Enter a valid mobile number. Country code comes from the dropdown.',
      'too-many-requests' => 'Too many OTP attempts. Wait a bit and try again.',
      'missing-client-identifier' || 'invalid-app-credential' =>
        'App verification failed. Add SHA-1/SHA-256 in Firebase Project Settings '
            'for Android, or upload an APNs key for iOS Phone Auth.',
      'quota-exceeded' =>
        'SMS quota exceeded for this project. Try again later or use a test number.',
      'network-request-failed' => 'Network error. Check your connection.',
      'invalid-verification-code' => 'The OTP you entered is incorrect.',
      'session-expired' => 'OTP expired. Tap Resend OTP and try again.',
      _ =>
        e.message?.isNotEmpty == true
            ? '${e.message} (${e.code})'
            : 'Phone sign-in failed (${e.code}).',
    };
  }

  String _googleFirebaseMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'operation-not-allowed':
        return 'Google sign-in is turned off. In Firebase Console open Authentication → Sign-in method and enable Google.';
      case 'invalid-credential':
      case 'invalid-id-token':
      case 'missing-id-token':
        final detail = (e.message ?? '').trim();
        return detail.isEmpty
            ? 'Firebase rejected the Google credential (${e.code}).'
            : 'Firebase rejected the Google credential: $detail';
      default:
        return _messageFor(e);
    }
  }

  String _messageFor(FirebaseAuthException e) {
    return switch (e.code) {
      'invalid-email' => 'Enter a valid email address.',
      'user-disabled' => 'This account has been disabled.',
      'user-not-found' => 'No account found for this email.',
      'wrong-password' ||
      'invalid-credential' => 'Incorrect email or password.',
      'email-already-in-use' => 'An account already exists for this email.',
      'weak-password' => 'Password must be at least 6 characters.',
      'operation-not-allowed' =>
        'This sign-in method is disabled in Firebase Console.',
      'network-request-failed' => 'Network error. Check your connection.',
      'too-many-requests' => 'Too many attempts. Try again later.',
      'invalid-phone-number' =>
        'Enter a valid mobile number. Country code is selected from the dropdown.',
      'invalid-verification-code' => 'The OTP you entered is incorrect.',
      _ => e.message ?? 'Authentication failed.',
    };
  }
}
