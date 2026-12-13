import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Firebase project: minik-ingilizce-d013f (English Class).
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    return android;
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDtfPWofE7krNEGstHhvx4fgkZ_Hs_zGU4',
    appId: '1:111254396652:android:31ebc7c6d52030e8e64fc9',
    messagingSenderId: '111254396652',
    projectId: 'minik-ingilizce-d013f',
    storageBucket: 'minik-ingilizce-d013f.firebasestorage.app',
  );

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDtfPWofE7krNEGstHhvx4fgkZ_Hs_zGU4',
    appId: '1:111254396652:web:b81719bf7cbe4360e64fc9',
    messagingSenderId: '111254396652',
    projectId: 'minik-ingilizce-d013f',
    authDomain: 'minik-ingilizce-d013f.firebaseapp.com',
    storageBucket: 'minik-ingilizce-d013f.firebasestorage.app',
  );
}
