import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/reel.dart';
import '../services/firebase_service.dart';

class ReelProvider with ChangeNotifier {
  List<Reel> _reels = [];
  List<Reel> _filteredReels = [];
  bool _isLoading = false;
  String? _error;
  String _selectedCategory = 'All';

  List<Reel> get reels => _reels;
  List<Reel> get filteredReels => _filteredReels;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String get selectedCategory => _selectedCategory;

  List<String> get categories {
    final categories = _reels.map((r) => r.category).toSet().toList();
    categories.insert(0, 'All');
    return categories;
  }

  Future<void> loadReels() async {
    _setLoading(true);
    _error = null;

    print('Loading reels from Firebase...');

    try {
      // Remove orderBy to avoid index requirement - we'll sort in memory instead
      final snapshot = await FirebaseService.reelsCollection.get();

      print('Firestore query completed, found ${snapshot.docs.length} reels');

      _reels = snapshot.docs
          .map((doc) => Reel.fromFirestore(doc))
          .toList();

      // Sort reels in memory by createdAt (newest first)
      _reels.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      // Update filtered reels
      _updateFilteredReels();

      print('Loaded ${_reels.length} reels from Firestore');
      print('Reels: ${_reels.map((r) => r.title).toList()}');

      // Debug: Print details of each reel
      for (final reel in _reels) {
        print('Reel: ${reel.title}');
        print('  Video URL: ${reel.videoUrl}');
        print('  Thumbnail URL: ${reel.thumbnailUrl}');
        print('  Video URL length: ${reel.videoUrl.length}');
        print('  Thumbnail URL length: ${reel.thumbnailUrl?.length ?? 0}');
      }

      // If no reels in Firebase, add some sample reels for demo
      if (_reels.isEmpty) {
        print('No reels found in Firebase, adding sample reels');
        _reels = [
          Reel(
            id: '1',
            title: 'Product Showcase',
            description: 'Amazing product demonstration',
            videoUrl: 'placeholder://video',
            thumbnailUrl: 'https://picsum.photos/300/400?random=1',
            category: 'Electronics',
            size: 'Medium',
            availableSizes: ['S', 'M', 'L', 'XL'],
            price: 0.0,
            stockQuantity: 100,
            isAvailable: true,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          Reel(
            id: '2',
            title: 'Behind the Scenes',
            description: 'See how we create our products',
            videoUrl: 'placeholder://video',
            thumbnailUrl: 'https://picsum.photos/300/400?random=2',
            category: 'Fashion',
            size: 'Large',
            availableSizes: ['XS', 'S', 'M', 'L', 'XL'],
            price: 0.0,
            stockQuantity: 50,
            isAvailable: true,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          Reel(
            id: '3',
            title: 'Customer Reviews',
            description: 'What our customers say about us',
            videoUrl: 'placeholder://video',
            thumbnailUrl: 'https://picsum.photos/300/400?random=3',
            category: 'Home',
            size: 'Small',
            availableSizes: ['S', 'M', 'L'],
            price: 0.0,
            stockQuantity: 75,
            isAvailable: true,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          Reel(
            id: '4',
            title: 'Sports Equipment',
            description: 'Latest sports gear showcase',
            videoUrl: 'placeholder://video',
            thumbnailUrl: 'https://picsum.photos/300/400?random=4',
            category: 'Sports',
            size: 'XL',
            availableSizes: ['M', 'L', 'XL', 'XXL'],
            price: 0.0,
            stockQuantity: 25,
            isAvailable: true,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          Reel(
            id: '5',
            title: 'Book Reviews',
            description: 'Must-read books this season',
            videoUrl: 'placeholder://video',
            thumbnailUrl: 'https://picsum.photos/300/400?random=5',
            category: 'Books',
            size: 'Medium',
            availableSizes: ['S', 'M', 'L'],
            price: 0.0,
            stockQuantity: 200,
            isAvailable: true,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
        ];

        // Add sample reels to Firebase for future use
        for (final reel in _reels) {
          try {
            await FirebaseService.reelsCollection.add(reel.toMap());
            print('Added sample reel to Firebase: ${reel.title}');
          } catch (e) {
            print('Error adding sample reel to Firebase: $e');
          }
        }
      }

      _setLoading(false);
    } catch (e) {
      print('Error loading reels: $e');
      _error = e.toString();

             // Fallback: Use sample reels if Firebase fails
       print('Using fallback sample reels due to Firebase error');
       _reels = [
         Reel(
           id: 'fallback-1',
           title: 'Product Showcase',
           description: 'Amazing product demonstration',
           videoUrl: 'placeholder://video',
           thumbnailUrl: 'https://picsum.photos/300/400?random=fallback1',
           category: 'Electronics',
           size: 'Medium',
           price: 0.0,
           stockQuantity: 100,
           isAvailable: true,
           createdAt: DateTime.now(),
           updatedAt: DateTime.now(),
         ),
         Reel(
           id: 'fallback-2',
           title: 'Behind the Scenes',
           description: 'See how we create our products',
           videoUrl: 'placeholder://video',
           thumbnailUrl: 'https://picsum.photos/300/400?random=fallback2',
           category: 'Fashion',
           size: 'Large',
           price: 0.0,
           stockQuantity: 50,
           isAvailable: true,
           createdAt: DateTime.now(),
           updatedAt: DateTime.now(),
         ),
         Reel(
           id: 'fallback-3',
           title: 'Customer Reviews',
           description: 'What our customers say about us',
           videoUrl: 'placeholder://video',
           thumbnailUrl: 'https://picsum.photos/300/400?random=fallback3',
           category: 'Home',
           size: 'Small',
           price: 0.0,
           stockQuantity: 75,
           isAvailable: true,
           createdAt: DateTime.now(),
           updatedAt: DateTime.now(),
         ),
       ];

      // Update filtered reels
      _updateFilteredReels();
      _setLoading(false);
    }
  }

  Future<void> addReel({
    required String title,
    required String description,
    required String videoUrl,
    String? thumbnailUrl,
    required String category,
    required String size,
    List<String>? availableSizes,
    required double price,
    required int stockQuantity,
    bool isAvailable = true,
  }) async {
    try {
      print('Adding reel: $title');
      print('Video URL: $videoUrl');
      print('Thumbnail URL: $thumbnailUrl');
      
      final docRef = await FirebaseService.reelsCollection.add({
        'title': title,
        'description': description,
        'videoUrl': videoUrl,
        'thumbnailUrl': thumbnailUrl,
        'category': category,
        'size': size,
        'availableSizes': availableSizes ?? ['S', 'M', 'L'],
        'price': price,
        'stockQuantity': stockQuantity,
        'isAvailable': isAvailable,
        'rating': 0.0,
        'reviewCount': 0,
        'createdAt': Timestamp.fromDate(DateTime.now()),
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });
      print('Reel added with ID: ${docRef.id}');
      await loadReels();
    } catch (e) {
      print('Error adding reel: $e');
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<void> updateReel({
    required String id,
    required String title,
    required String description,
    required String category,
    required String size,
    List<String>? availableSizes,
    required double price,
    required int stockQuantity,
    bool isAvailable = true,
  }) async {
    try {
      await FirebaseService.reelsCollection.doc(id).update({
        'title': title,
        'description': description,
        'category': category,
        'size': size,
        'availableSizes': availableSizes ?? ['S', 'M', 'L'],
        'price': price,
        'stockQuantity': stockQuantity,
        'isAvailable': isAvailable,
        'updatedAt': DateTime.now().toIso8601String(),
      });

      await loadReels();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<void> deleteReel(String id) async {
    try {
      await FirebaseService.reelsCollection.doc(id).delete();
      await loadReels();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  void setSelectedCategory(String category) {
    _selectedCategory = category;
    _updateFilteredReels();
    notifyListeners();
  }

  void _updateFilteredReels() {
    if (_selectedCategory == 'All') {
      _filteredReels = List.from(_reels);
    } else {
      _filteredReels = _reels.where((reel) => reel.category == _selectedCategory).toList();
    }
  }
}
