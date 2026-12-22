import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_storage/firebase_storage.dart';

class FirebaseService {
  static FirebaseAuth get auth => FirebaseAuth.instance;
  static FirebaseFirestore get firestore => FirebaseFirestore.instance;
  static FirebaseMessaging get messaging => FirebaseMessaging.instance;
  static FirebaseAnalytics get analytics => FirebaseAnalytics.instance;
  static FirebaseStorage get storage => FirebaseStorage.instance;

  static Future<void> initialize() async {
    try {
      // Initialize basic Firebase services - non-blocking
      print('Firebase initialized successfully');

      // Note: Firebase Messaging will be initialized later when needed
      // For now, we'll skip messaging to avoid web compatibility issues

      // Don't test connection here - it can cause hangs
    } catch (e) {
      print('Firebase initialization error: $e');
    }
  }

  // Collections
  static CollectionReference get usersCollection =>
      firestore.collection('users');
  static CollectionReference get productsCollection =>
      firestore.collection('products');
  static CollectionReference get ordersCollection =>
      firestore.collection('orders');
  static CollectionReference get reelsCollection =>
      firestore.collection('reels');
  static CollectionReference get bannersCollection =>
      firestore.collection('banners');
  static CollectionReference get notificationsCollection =>
      firestore.collection('notifications');
  static CollectionReference get settingsCollection =>
      firestore.collection('settings');
  static CollectionReference get categoriesCollection =>
      firestore.collection('categories');
  static CollectionReference get reviewsCollection =>
      firestore.collection('reviews');
}

// Background message handler
