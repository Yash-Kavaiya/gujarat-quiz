// Firebase project: quiz-app-03291389-f040b
// Same format `flutterfire configure` generates. These client keys are public
// by design; access is controlled by firestore.rules.
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError(
            'Firebase is not configured for $defaultTargetPlatform.');
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyCqv5JY2PT_h1cq7wmtCQb2fm090agkiaU',
    appId: '1:591413890549:web:dee750eed7aebf8570e4bc',
    messagingSenderId: '591413890549',
    projectId: 'quiz-app-03291389-f040b',
    authDomain: 'quiz-app-03291389-f040b.firebaseapp.com',
    storageBucket: 'quiz-app-03291389-f040b.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCG-tB_WJVlRNUsJMX6j5y6NZXkGYyJyMI',
    appId: '1:591413890549:android:6d67e1925b14f8e370e4bc',
    messagingSenderId: '591413890549',
    projectId: 'quiz-app-03291389-f040b',
    storageBucket: 'quiz-app-03291389-f040b.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyAhPmdjpKC5XgTSRou304YRwJ4Q5FjIKKA',
    appId: '1:591413890549:ios:9aee6a39ae63fe7670e4bc',
    messagingSenderId: '591413890549',
    projectId: 'quiz-app-03291389-f040b',
    storageBucket: 'quiz-app-03291389-f040b.firebasestorage.app',
    iosBundleId: 'com.gujaratquiz.gujaratQuiz',
  );
}
