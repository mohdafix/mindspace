// File: lib/firebase_options.dart
// PLACEHOLDER — Run `flutterfire configure` to generate real configuration.

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform, kIsWeb;

/// Placeholder Firebase configuration.
/// Replace with real values by running:
///   flutterfire configure
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not configured for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDriihoGnGmUX_vTzOq2KZKyjEzosL0jzc',
    appId: '1:707232007764:web:07dbe8a6c6fe567564cfc1',
    messagingSenderId: '707232007764',
    projectId: 'mindspace-9974f',
    authDomain: 'mindspace-9974f.firebaseapp.com',
    storageBucket: 'mindspace-9974f.firebasestorage.app',
    measurementId: 'G-L6NN1NX4M6',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyATfduUhZi1oWkur8HOO_5oXIYne_nevRg',
    appId: '1:707232007764:android:6250ac6748f19a9164cfc1',
    messagingSenderId: '707232007764',
    projectId: 'mindspace-9974f',
    storageBucket: 'mindspace-9974f.firebasestorage.app',
  );
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'YOUR-API-KEY',
    appId: 'YOUR-APP-ID',
    messagingSenderId: 'YOUR-SENDER-ID',
    projectId: 'YOUR-PROJECT-ID',
    storageBucket: 'YOUR-STORAGE-BUCKET',
    iosBundleId: 'com.mindspace.mindspace',
  );
}
