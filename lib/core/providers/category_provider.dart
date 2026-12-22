import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/firebase_service.dart';
import '../services/data_status.dart';

class CategoryProvider extends SafeChangeNotifier {
  List<String> _categories = [];
  bool _isLoading = false;
  String? _error;

  List<String> get categories {
    // Return only categories from Firestore, sorted alphabetically
    final sortedCategories = List<String>.from(_categories);
    sortedCategories.sort();
    return sortedCategories;
  }

  /// Keeps categories discoverable even if a legacy product or reel exists
  /// before its matching category document was created in Firestore.
  List<String> categoriesFor(Iterable<String> additionalNames) {
    final byName = <String, String>{};
    for (final name in [..._categories, ...additionalNames]) {
      final trimmed = name.trim();
      if (trimmed.isEmpty || trimmed.toLowerCase() == 'all') continue;
      byName.putIfAbsent(trimmed.toLowerCase(), () => trimmed);
    }
    final result = byName.values.toList()..sort();
    return result;
  }

  bool get isLoading => _isLoading;
  String? get error => _error;

  final _readCache = ReadCache();
  Future<void> ensureLoaded() =>
      _readCache.isFresh() ? Future.value() : loadCategories();
  Future<void> loadCategories() => _loadCategories();

  Future<void> _loadCategories() {
    _readCache.invalidate();
    return _readCache.run(_fetchData, succeeded: () => _error == null);
  }

  Future<void> _fetchData() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final snapshot = await FirebaseService.categoriesCollection
          .get()
          .timeout(dataReadTimeout);
      final fetched = snapshot.docs
          .map((d) => (d.data() as Map<String, dynamic>)['name'] as String?)
          .whereType<String>()
          .toSet()
          .toList()
        ..sort();
      _categories = fetched;

      // Log for debugging - this will help identify if defaults are being added
      print(
          'Loaded ${_categories.length} categories from database: $_categories');
    } catch (e) {
      _error = dataErrorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addCategory(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    try {
      // Only prevent duplicates within the custom categories list (case-insensitive)
      final exists =
          _categories.any((c) => c.toLowerCase() == trimmed.toLowerCase());
      if (exists) return;
      await FirebaseService.categoriesCollection.add({
        'name': trimmed,
        'createdAt': Timestamp.fromDate(DateTime.now()),
      });
      await loadCategories();
    } catch (e) {
      _error = dataErrorMessage(e);
      notifyListeners();
    }
  }

  Future<void> deleteCategory(String name) async {
    try {
      final query = await FirebaseService.categoriesCollection
          .where('name', isEqualTo: name)
          .get()
          .timeout(dataReadTimeout);
      for (final doc in query.docs) {
        await doc.reference.delete();
      }
      await loadCategories();
    } catch (e) {
      _error = dataErrorMessage(e);
      notifyListeners();
    }
  }

  Future<void> updateCategory(String oldName, String newName) async {
    final trimmedNewName = newName.trim();
    if (trimmedNewName.isEmpty) return;

    try {
      // Check if the new name already exists (case-insensitive)
      final exists = _categories
          .any((c) => c.toLowerCase() == trimmedNewName.toLowerCase());
      if (exists && trimmedNewName.toLowerCase() != oldName.toLowerCase()) {
        throw Exception('Category with this name already exists');
      }

      // Find and update the category in Firestore
      final query = await FirebaseService.categoriesCollection
          .where('name', isEqualTo: oldName)
          .get()
          .timeout(dataReadTimeout);

      if (query.docs.isNotEmpty) {
        // Update existing category
        await query.docs.first.reference.update({
          'name': trimmedNewName,
          'updatedAt': Timestamp.fromDate(DateTime.now()),
        });
      } else {
        throw Exception('Category not found');
      }

      await loadCategories();
    } catch (e) {
      _error = dataErrorMessage(e);
      notifyListeners();
      rethrow;
    }
  }

  bool isDefaultCategory(String name) {
    // Since we removed hardcoded defaults, we can check if it's a "default"
    // by looking at the Firestore document's isDefault field
    // For now, we'll treat all categories equally - no special default handling
    return false;
  }

  // Method to clear all existing categories (useful for removing defaults)
  Future<void> clearAllCategories() async {
    try {
      final snapshot = await FirebaseService.categoriesCollection
          .get()
          .timeout(dataReadTimeout);
      for (final doc in snapshot.docs) {
        await doc.reference.delete();
      }
      _categories.clear();
      notifyListeners();
    } catch (e) {
      _error = dataErrorMessage(e);
      notifyListeners();
    }
  }

  // Method to completely reset categories collection and remove any defaults
  Future<void> resetCategoriesCollection() async {
    try {
      // Delete all documents in the categories collection
      final snapshot = await FirebaseService.categoriesCollection
          .get()
          .timeout(dataReadTimeout);
      final batch = FirebaseService.firestore.batch();

      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();

      // Clear local state
      _categories.clear();
      notifyListeners();

      print(
          'Categories collection completely reset - no default categories will be added');
    } catch (e) {
      _error = dataErrorMessage(e);
      notifyListeners();
      print('Error resetting categories collection: $e');
    }
  }
}
