import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/product_model.dart';
import '../services/firebase_service.dart';
import '../services/data_status.dart';

class ProductProvider extends SafeChangeNotifier {
  List<ProductModel> _products = [];
  List<ProductModel> _filteredProducts = [];
  bool _isLoading = false;
  String? _error;
  String _selectedCategory = 'All';

  List<ProductModel> get products => _products;
  List<ProductModel> get filteredProducts => _filteredProducts;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String get selectedCategory => _selectedCategory;

  List<String> get categories {
    final categories = _products.map((p) => p.category).toSet().toList();
    categories.insert(0, 'All');
    return categories;
  }

  ProductProvider() {
    // Don't load products automatically - let screens call loadProducts() when needed
  }

  final _readCache = ReadCache();
  Future<void> ensureLoaded({bool adminView = false}) =>
      _readCache.isFresh('$adminView')
          ? Future.value()
          : loadProducts(adminView: adminView);
  Future<void> loadProducts({bool adminView = false}) =>
      _loadProducts(adminView);

  Future<void> _loadProducts(bool adminView) {
    _readCache.invalidate();
    return _readCache.run(() => _fetchProducts(adminView: adminView),
        scope: '$adminView', succeeded: () => _error == null);
  }

  Future<void> _fetchProducts({bool adminView = false}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      Query query = FirebaseService.productsCollection;

      // For admin view, load all products (including unavailable ones)
      // For user view, only load available products
      if (!adminView) {
        query = query.where('isAvailable', isEqualTo: true);
      }

      // Remove orderBy to avoid index requirement - we'll sort in memory instead
      final snapshot = await query.get().timeout(dataReadTimeout);

      _products =
          snapshot.docs.map((doc) => ProductModel.fromFirestore(doc)).toList();

      // Sort products in memory by createdAt (newest first)
      _products.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      _filterProducts();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      print('Error loading products: $e');
      _error = dataErrorMessage(e);

      _products = [];
      _filterProducts();
      _isLoading = false;
      notifyListeners();
    }
  }

  void filterByCategory(String category) {
    _selectedCategory = category;
    _filterProducts();
    notifyListeners();
  }

  void searchProducts(String query) {
    if (query.isEmpty) {
      _filterProducts();
    } else {
      _filteredProducts = _products.where((product) {
        return product.title.toLowerCase().contains(query.toLowerCase()) ||
            product.description.toLowerCase().contains(query.toLowerCase()) ||
            product.category.toLowerCase().contains(query.toLowerCase());
      }).toList();
    }
    notifyListeners();
  }

  void _filterProducts() {
    if (_selectedCategory == 'All') {
      _filteredProducts = _products;
    } else {
      _filteredProducts = _products
          .where((product) => product.category == _selectedCategory)
          .toList();
    }
  }

  Future<bool> addProduct(ProductModel product) async {
    try {
      print('Adding product: ${product.title}');
      final docRef =
          await FirebaseService.productsCollection.add(product.toMap());
      print('Product added with ID: ${docRef.id}');
      await loadProducts(adminView: true);
      return true;
    } catch (e) {
      print('Error adding product: $e');
      _error = dataErrorMessage(e);
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateProduct(ProductModel product) async {
    try {
      await FirebaseService.productsCollection
          .doc(product.id)
          .update(product.toMap());
      await loadProducts(adminView: true);
      return true;
    } catch (e) {
      _error = dataErrorMessage(e);
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteProduct(String productId) async {
    try {
      await FirebaseService.productsCollection.doc(productId).delete();
      await loadProducts(adminView: true);
      return true;
    } catch (e) {
      _error = dataErrorMessage(e);
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  ProductModel? getProductById(String id) {
    try {
      return _products.firstWhere((product) => product.id == id);
    } catch (e) {
      return null;
    }
  }
}
