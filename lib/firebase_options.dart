// File generated manually for Firebase project mysphere-d29f7.
// WARNING: Android applicationId / iOS bundle id are now com.mpaise.mpaise.
// Re-register apps in Firebase Console and replace google-services.json,
// GoogleService-Info.plist, and regenerate this file (flutterfire configure).
// iosBundleId below still reflects the OLD registered app until you do.
// ignore_for_file: lines_longer_than_80_chars

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'DefaultFirebaseOptions have not been configured for web.',
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBa9OR-LaEnXZj0lWKlMLENsh3o803QOgI',
    appId: '1:1044243759758:android:47e59521752b6bae99ffdf',
    messagingSenderId: '1044243759758',
    projectId: 'mysphere-d29f7',
    storageBucket: 'mysphere-d29f7.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDBQhzsnsRnBY4Xj23e0ZfLY3wAFJhigqE',
    appId: '1:1044243759758:ios:6a41a249567d9ceb99ffdf',
    messagingSenderId: '1044243759758',
    projectId: 'mysphere-d29f7',
    storageBucket: 'mysphere-d29f7.firebasestorage.app',
    iosBundleId: 'com.mysphere.mysphere',
  );
}
