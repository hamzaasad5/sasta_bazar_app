import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
///
/// Example:
/// ```dart
/// import 'firebase_options.dart';
/// // ...
/// await Firebase.initializeApp(
///   options: DefaultFirebaseOptions.currentPlatform,
/// );
/// ```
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
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for windows - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  // Replace these values with your actual Firebase project configuration
  // You can find these values in your Firebase Console > Project Settings > General > Your apps

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyCEYgb_OiEBfGdqUwA9UadRRuE2cEVta8Y',
    appId: '1:527610996734:web:c3c09070c5b41fb10a82af',
    messagingSenderId: '527610996734',
    projectId: 'ecommerce-flutter-app-5f7ba',
    authDomain: 'ecommerce-flutter-app-5f7ba.firebaseapp.com',
    storageBucket: 'ecommerce-flutter-app-5f7ba.appspot.com',
    measurementId: 'YOUR-MEASUREMENT-ID',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyD_km1BPUc4-VMHsppaWUasCbha_4Annes',
    appId: '1:508364122173:android:68900487f0c09fd2dba254',
    messagingSenderId: '508364122173',
    projectId: 'sasta-bazar-by-nabeela-adnan',
    storageBucket: 'sasta-bazar-by-nabeela-adnan.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDC6HSUk7oYw08MOcPZyEO8M4qiC4RuzPY',
    appId: '1:508364122173:ios:d5b17a661de684badba254',
    messagingSenderId: '508364122173',
    projectId: 'sasta-bazar-by-nabeela-adnan',
    storageBucket: 'sasta-bazar-by-nabeela-adnan.firebasestorage.app',
    iosBundleId: 'com.sastabazar.sastabazar-app',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'YOUR-MACOS-API-KEY',
    appId: 'YOUR-MACOS-APP-ID',
    messagingSenderId: 'YOUR-SENDER-ID',
    projectId: 'ecommerce-flutter-app-5f7ba',
    storageBucket: 'ecommerce-flutter-app-5f7ba.appspot.com',
    iosBundleId: 'com.example.ecommerceFlutterApp',
  );
}
