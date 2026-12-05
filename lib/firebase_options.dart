import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Firebase demo project "smart-secretariat-demo". These values only identify
/// the project (they are not secrets); access is protected by the Firestore
/// security rules in firestore.rules.
abstract final class DefaultFirebaseOptions {
  static const web = FirebaseOptions(
    apiKey: 'AIzaSyDWYKLXx7Vve-Ts06mfHMq2GXfTObz2vdM',
    authDomain: 'smart-secretariat-demo.firebaseapp.com',
    projectId: 'smart-secretariat-demo',
    storageBucket: 'smart-secretariat-demo.firebasestorage.app',
    messagingSenderId: '730754396993',
    appId: '1:730754396993:web:8359dbab4a2e360e0d27c0',
  );

  /// From android/app/google-services.json.
  static const FirebaseOptions? android = FirebaseOptions(
    apiKey: 'AIzaSyAosHMbOwJpRk8D9a47UdIfL4mkf_REC0Y',
    appId: '1:730754396993:android:9e421ed26d802afc0d27c0',
    messagingSenderId: '730754396993',
    projectId: 'smart-secretariat-demo',
    storageBucket: 'smart-secretariat-demo.firebasestorage.app',
  );

  /// Options for the current platform, or null when this platform is not
  /// registered yet (the app then runs on the in-memory demo data).
  static FirebaseOptions? get currentPlatform {
    if (kIsWeb) return web;
    if (defaultTargetPlatform == TargetPlatform.android) return android;
    return null;
  }
}
