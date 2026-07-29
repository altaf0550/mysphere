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
  return ref.watch(firebaseAuthProvider).authStateChanges();
});

final currentUserProvider = Provider<User?>((ref) {
  return ref.watch(authStateProvider).valueOrNull;
});

final authControllerProvider = Provider<AuthController>((ref) {
  return AuthController(ref.watch(firebaseAuthProvider));
});

/// True when user needs onboarding (first Google sign-in with no Firestore doc)
final needsOnboardingProvider = StateProvider<bool>((ref) => false);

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
    return _auth.currentUser?.providerData
            .map((p) => p.providerId)
            .toList() ??
        [];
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
      await _bindUser(cred.user, method: 'email');
      return null;
    } on FirebaseAuthException catch (e) {
      return _messageFor(e);
    } catch (e, st) {
      await FirebaseCrashlytics.instance.recordError(e, st);
      return 'Sign in failed. Please try again.';
    }
  }

  Future<String?> signInWithPhone({
    required String phone,
    required Future<String?> Function(String verificationId) onCodeSent,
  }) async {
    try {
      String? verificationIdResult;
      String? errorMessage;

      await _auth.verifyPhoneNumber(
        phoneNumber: phone.trim(),
        timeout: const Duration(seconds: 60),
        verificationCompleted: (credential) async {
          final cred = await _auth.signInWithCredential(credential);
          await _bindUser(cred.user, method: 'phone');
        },
        verificationFailed: (e) {
          errorMessage = _messageFor(e);
        },
        codeSent: (id, _) {
          verificationIdResult = id;
        },
        codeAutoRetrievalTimeout: (_) {},
      );

      // Wait briefly for callbacks
      await Future.delayed(const Duration(seconds: 2));

      if (errorMessage != null) return errorMessage;
      if (verificationIdResult == null) return 'Could not send OTP. Try again.';

      final smsCode = await onCodeSent(verificationIdResult!);
      if (smsCode == null || smsCode.isEmpty) return null; // user cancelled

      final credential = PhoneAuthProvider.credential(
        verificationId: verificationIdResult!,
        smsCode: smsCode,
      );
      final cred = await _auth.signInWithCredential(credential);
      await _bindUser(cred.user, method: 'phone');
      return null;
    } on FirebaseAuthException catch (e) {
      return _messageFor(e);
    } catch (e, st) {
      await FirebaseCrashlytics.instance.recordError(e, st);
      return 'Phone sign-in failed. Please try again.';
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
      await cred.user?.reload();
      await _bindUser(_auth.currentUser, method: 'email');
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
        await _bindUser(cred.user, method: 'google');
        return (null, isNew);
      }

      final googleUser = await GoogleSignIn.instance.authenticate();
      final googleAuth = googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );
      final cred = await _auth.signInWithCredential(credential);
      final isNew = cred.additionalUserInfo?.isNewUser ?? false;
      await _bindUser(cred.user, method: 'google');

      if (isNew && cred.user != null) {
        await _createUserDoc(cred.user!);
      }

      return (null, isNew);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return (null, false);
      return ('Google sign-in failed. Check Firebase Console setup.', false);
    } on FirebaseAuthException catch (e) {
      return (_messageFor(e), false);
    } catch (e, st) {
      await FirebaseCrashlytics.instance.recordError(e, st);
      return ('Google sign-in failed. Enable Google provider and add SHA-1.', false);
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

  Future<void> _createUserDoc(User user) async {
    final doc = FirebaseFirestore.instance.collection('users').doc(user.uid);
    final snap = await doc.get();
    if (!snap.exists) {
      await doc.set({
        'displayName': user.displayName ?? '',
        'email': user.email,
        'avatarUrl': user.photoURL,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> _bindUser(User? user, {String method = 'email'}) async {
    if (user == null) return;
    await FirebaseCrashlytics.instance.setUserIdentifier(user.uid);
    await FirebaseAnalytics.instance.setUserId(id: user.uid);
    await FirebaseAnalytics.instance.logLogin(loginMethod: method);
  }

  String _messageFor(FirebaseAuthException e) {
    return switch (e.code) {
      'invalid-email' => 'Enter a valid email address.',
      'user-disabled' => 'This account has been disabled.',
      'user-not-found' => 'No account found for this email.',
      'wrong-password' || 'invalid-credential' =>
        'Incorrect email or password.',
      'email-already-in-use' => 'An account already exists for this email.',
      'weak-password' => 'Password must be at least 6 characters.',
      'operation-not-allowed' =>
        'This sign-in method is disabled in Firebase Console.',
      'network-request-failed' => 'Network error. Check your connection.',
      'too-many-requests' => 'Too many attempts. Try again later.',
      'invalid-phone-number' => 'Enter a valid phone number with country code.',
      'invalid-verification-code' => 'The OTP you entered is incorrect.',
      _ => e.message ?? 'Authentication failed.',
    };
  }
}
