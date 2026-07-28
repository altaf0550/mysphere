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

class AuthController {
  AuthController(this._auth);

  final FirebaseAuth _auth;

  User? get currentUser => _auth.currentUser;

  Future<String?> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await _bindUser(cred.user);
      return null;
    } on FirebaseAuthException catch (e) {
      return _messageFor(e);
    } catch (e, st) {
      await FirebaseCrashlytics.instance.recordError(e, st);
      return 'Sign in failed. Please try again.';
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
      await _bindUser(_auth.currentUser);
      await FirebaseAnalytics.instance.logSignUp(signUpMethod: 'email');
      return null;
    } on FirebaseAuthException catch (e) {
      return _messageFor(e);
    } catch (e, st) {
      await FirebaseCrashlytics.instance.recordError(e, st);
      return 'Registration failed. Please try again.';
    }
  }

  Future<String?> signInWithGoogle() async {
    try {
      if (kIsWeb) {
        final provider = GoogleAuthProvider();
        final cred = await _auth.signInWithPopup(provider);
        await _bindUser(cred.user);
        return null;
      }

      final googleUser = await GoogleSignIn.instance.authenticate();
      final googleAuth = googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );
      final cred = await _auth.signInWithCredential(credential);
      await _bindUser(cred.user);
      await FirebaseAnalytics.instance.logLogin(loginMethod: 'google');
      return null;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      return 'Google sign-in failed. Check Firebase Console setup.';
    } on FirebaseAuthException catch (e) {
      return _messageFor(e);
    } catch (e, st) {
      await FirebaseCrashlytics.instance.recordError(e, st);
      return 'Google sign-in failed. Enable Google provider and add SHA-1.';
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

  Future<void> _bindUser(User? user) async {
    if (user == null) return;
    await FirebaseCrashlytics.instance.setUserIdentifier(user.uid);
    await FirebaseAnalytics.instance.setUserId(id: user.uid);
    await FirebaseAnalytics.instance.logLogin(loginMethod: 'email');
  }

  String _messageFor(FirebaseAuthException e) {
    return switch (e.code) {
      'invalid-email' => 'Enter a valid email address.',
      'user-disabled' => 'This account has been disabled.',
      'user-not-found' => 'No account found for this email.',
      'wrong-password' || 'invalid-credential' => 'Incorrect email or password.',
      'email-already-in-use' => 'An account already exists for this email.',
      'weak-password' => 'Password must be at least 6 characters.',
      'operation-not-allowed' =>
        'This sign-in method is disabled in Firebase Console.',
      'network-request-failed' => 'Network error. Check your connection.',
      _ => e.message ?? 'Authentication failed.',
    };
  }
}
