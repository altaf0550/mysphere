// File generated manually for Firebase project mysphere-d29f7.
// Android and iOS both use the com.mpaise.mpaise Firebase apps.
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
    appId: '1:1044243759758:android:1ccde77a49641d4d99ffdf',
    messagingSenderId: '1044243759758',
    projectId: 'mysphere-d29f7',
    storageBucket: 'mysphere-d29f7.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDBQhzsnsRnBY4Xj23e0ZfLY3wAFJhigqE',
    appId: '1:1044243759758:ios:9acc530632a7e17299ffdf',
    messagingSenderId: '1044243759758',
    projectId: 'mysphere-d29f7',
    storageBucket: 'mysphere-d29f7.firebasestorage.app',
    iosClientId:
        '1044243759758-02hlt2llqk21026ud2jf909kjjiddpp0.apps.googleusercontent.com',
    iosBundleId: 'com.mpaise.mpaise',
  );
}
