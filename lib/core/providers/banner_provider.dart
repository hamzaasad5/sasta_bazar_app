import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/firebase_service.dart';
import '../services/image_storage_service.dart';
import '../models/reel_model.dart';

class BannerProvider extends ChangeNotifier {
  final List<BannerModel> _banners = [];
  bool _isLoading = false;
  String? _error;

  List<BannerModel> get banners => List.unmodifiable(_banners);
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadBanners() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final snap = await FirebaseService.bannersCollection
          .where('isActive', isEqualTo: true)
          .get();
      _banners
        ..clear()
        ..addAll(snap.docs.map((d) {
          final m = BannerModel.fromFirestore(d);
          // If the Firestore field contains a Hive key/data URL, resolve to a usable URL/data
          final resolved = ImageStorageService.getImageData(m.imageURL);
          return BannerModel(
            id: m.id,
            imageURL: resolved ?? m.imageURL,
            title: m.title,
            link: m.link,
            isActive: m.isActive,
            createdAt: m.createdAt,
          );
        }));
      // Newest first
      _banners.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } on FirebaseException catch (e) {
      _error = e.message;
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}


