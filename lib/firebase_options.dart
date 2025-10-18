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
    apiKey: 'AIzaSyCEYgb_OiEBfGdqUwA9UadRRuE2cEVta8Y',
    appId: '1:527610996734:android:43c1d510ed2eaaa70a82af',
    messagingSenderId: '527610996734',
    projectId: 'ecommerce-flutter-app-5f7ba',
    storageBucket: 'ecommerce-flutter-app-5f7ba.appspot.com',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyCEYgb_OiEBfGdqUwA9UadRRuE2cEVta8Y',
    appId: '1:527610996734:ios:1b66a5d524638ed90a82af',
    messagingSenderId: '527610996734',
    projectId: 'ecommerce-flutter-app-5f7ba',
    storageBucket: 'ecommerce-flutter-app-5f7ba.appspot.com',
    iosBundleId: 'com.example.ecommerceFlutterApp',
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
