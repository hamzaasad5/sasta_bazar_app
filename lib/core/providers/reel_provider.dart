import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/reel.dart';
import '../services/firebase_service.dart';
import '../services/data_status.dart';

class ReelProvider extends SafeChangeNotifier {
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

  final _readCache = ReadCache();
  Future<void> ensureLoaded() =>
      _readCache.isFresh() ? Future.value() : loadReels();
  Future<void> loadReels() => _loadReels();

  Future<void> _loadReels() {
    _readCache.invalidate();
    return _readCache.run(_fetchData, succeeded: () => _error == null);
  }

  Future<void> _fetchData() async {
    _setLoading(true);
    _error = null;

    try {
      // Remove orderBy to avoid index requirement - we'll sort in memory instead
      final snapshot =
          await FirebaseService.reelsCollection.get().timeout(dataReadTimeout);

      _reels = snapshot.docs.map((doc) => Reel.fromFirestore(doc)).toList();

      // Sort reels in memory by createdAt (newest first)
      _reels.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      // Update filtered reels
      _updateFilteredReels();

      // If no reels in Firebase, add some sample reels for demo
      _setLoading(false);
    } catch (e) {
      print('Error loading reels: $e');
      _error = dataErrorMessage(e);

      _reels = [];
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
      _error = dataErrorMessage(e);
      notifyListeners();
      rethrow;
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
    String? videoUrl,
  }) async {
    try {
      final updates = <String, dynamic>{
        'title': title,
        'description': description,
        'category': category,
        'size': size,
        'availableSizes': availableSizes ?? ['S', 'M', 'L'],
        'price': price,
        'stockQuantity': stockQuantity,
        'isAvailable': isAvailable,
        'updatedAt': DateTime.now().toIso8601String(),
      };
      if (videoUrl != null) updates['videoUrl'] = videoUrl;
      await FirebaseService.reelsCollection.doc(id).update(updates);

      await loadReels();
    } catch (e) {
      _error = dataErrorMessage(e);
      notifyListeners();
      rethrow;
    }
  }

  Future<void> deleteReel(String id) async {
    try {
      await FirebaseService.reelsCollection.doc(id).delete();
      await loadReels();
    } catch (e) {
      _error = dataErrorMessage(e);
      notifyListeners();
      rethrow;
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
      _filteredReels =
          _reels.where((reel) => reel.category == _selectedCategory).toList();
    }
  }
}
