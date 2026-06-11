// ┌─────────────────────────────────────────────────────────────────────────┐
// │  THIS FILE IS A PLACEHOLDER                                            │
// │                                                                         │
// │  Replace this file by running FlutterFire CLI:                         │
// │                                                                         │
// │  1. Install FlutterFire CLI (one-time):                                │
// │     dart pub global activate flutterfire_cli                           │
// │                                                                         │
// │  2. Create a Firebase project at https://console.firebase.google.com   │
// │                                                                         │
// │  3. Run this in your project root:                                     │
// │     flutterfire configure                                              │
// │                                                                         │
// │  This will auto-generate a proper firebase_options.dart with your      │
// │  project's API keys, app IDs, and platform configurations.             │
// └─────────────────────────────────────────────────────────────────────────┘

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for the current platform.
/// REPLACE THIS FILE using `flutterfire configure`.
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
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.macOS:
        throw UnsupportedError('macOS is not configured — run flutterfire configure');
      case TargetPlatform.linux:
        throw UnsupportedError('Linux is not configured — run flutterfire configure');
      default:
        throw UnsupportedError('Unsupported platform');
    }
  }

  // ─── PLACEHOLDER VALUES — REPLACE WITH YOUR REAL CONFIG ──────────────

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyA3LNofbw7XMu-XmxuukMPkyqlKfA0xPaQ',
    appId: '1:907330537253:web:9eab717c99b960996efccc',
    messagingSenderId: '907330537253',
    projectId: 'saapms-3eb65',
    authDomain: 'saapms-3eb65.firebaseapp.com',
    storageBucket: 'saapms-3eb65.firebasestorage.app',
    measurementId: 'G-8PKNMTD2LL',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDDSxXg8bfbKTm3_fZh_Adjmv1DpVsl95c',
    appId: '1:907330537253:android:983b0301894fcb966efccc',
    messagingSenderId: '907330537253',
    projectId: 'saapms-3eb65',
    storageBucket: 'saapms-3eb65.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyA3LNofbw7XMu-XmxuukMPkyqlKfA0xPaQ',
    appId: '1:907330537253:ios:d1e8f6a050e7474f6efccc',
    messagingSenderId: '907330537253',
    projectId: 'saapms-3eb65',
    storageBucket: 'saapms-3eb65.firebasestorage.app',
    iosBundleId: 'com.example.saapms',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyA3LNofbw7XMu-XmxuukMPkyqlKfA0xPaQ',
    appId: '1:907330537253:web:2f81f6a050e7474f6efccc',
    messagingSenderId: '907330537253',
    projectId: 'saapms-3eb65',
    authDomain: 'saapms-3eb65.firebaseapp.com',
    storageBucket: 'saapms-3eb65.firebasestorage.app',
    measurementId: 'G-86X1CJRF8Z',
  );

}