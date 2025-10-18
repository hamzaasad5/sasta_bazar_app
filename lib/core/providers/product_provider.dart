import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/product_model.dart';
import '../services/firebase_service.dart';
import '../utils/image_utils.dart';

class ProductProvider extends ChangeNotifier {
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

  Future<void> loadProducts({bool adminView = false}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    print('Loading products with adminView: $adminView');

    // Test image URL validation
    ImageUtils.testImageUrlValidation();

    try {
      Query query = FirebaseService.productsCollection;
      
      // For admin view, load all products (including unavailable ones)
      // For user view, only load available products
      if (!adminView) {
        print('Filtering for available products only');
        query = query.where('isAvailable', isEqualTo: true);
      } else {
        print('Loading all products (admin view)');
      }
      
      // Remove orderBy to avoid index requirement - we'll sort in memory instead
      final snapshot = await query.get();

      print('Firestore query completed, found ${snapshot.docs.length} documents');

      _products = snapshot.docs
          .map((doc) => ProductModel.fromFirestore(doc))
          .toList();
      
      // Sort products in memory by createdAt (newest first)
      _products.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      
      print('Loaded ${_products.length} products from Firestore');
      print('Products: ${_products.map((p) => p.title).toList()}');
      
      // If no products in Firebase, add some sample products for demo
      if (_products.isEmpty) {
        print('No products found in Firebase, adding sample products');
        _products = [
          ProductModel(
            id: '1',
            title: 'Wireless Headphones',
            description: 'High-quality wireless headphones with noise cancellation',
            price: 9999.99,
            images: ImageUtils.getPlaceholderImages(1),
            category: 'Electronics',
            size: 'Medium',
            isAvailable: true,
            stockQuantity: 50,
            rating: 4.5,
            reviewCount: 128,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          ProductModel(
            id: '2',
            title: 'Smartphone Case',
            description: 'Durable protective case for smartphones',
            price: 1999.99,
            images: ImageUtils.getPlaceholderImages(1),
            category: 'Electronics',
            size: 'Large',
            isAvailable: true,
            stockQuantity: 100,
            rating: 4.2,
            reviewCount: 89,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          ProductModel(
            id: '3',
            title: 'Running Shoes',
            description: 'Comfortable running shoes for athletes',
            price: 7999.99,
            images: ImageUtils.getPlaceholderImages(1),
            category: 'Sports',
            size: '9',
            isAvailable: true,
            stockQuantity: 30,
            rating: 4.7,
            reviewCount: 156,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          ProductModel(
            id: '4',
            title: 'Coffee Mug',
            description: 'Ceramic coffee mug with beautiful design',
            price: 1299.99,
            images: ImageUtils.getPlaceholderImages(1),
            category: 'Home',
            size: '350ml',
            isAvailable: true,
            stockQuantity: 75,
            rating: 4.0,
            reviewCount: 42,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
        ];
        
        // Add sample products to Firebase for future use
        for (final product in _products) {
          try {
            await FirebaseService.productsCollection.add(product.toMap());
            print('Added sample product to Firebase: ${product.title}');
          } catch (e) {
            print('Error adding sample product to Firebase: $e');
          }
        }
      }
      
      _filterProducts();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      print('Error loading products: $e');
      _error = e.toString();
      
      // Fallback: Use sample products if Firebase fails
      print('Using fallback sample products due to Firebase error');
      _products = [
        ProductModel(
          id: 'fallback-1',
          title: 'Wireless Headphones',
          description: 'High-quality wireless headphones with noise cancellation',
          price: 9999.99,
          images: ImageUtils.getPlaceholderImages(1),
          category: 'Electronics',
          size: 'Medium',
          isAvailable: true,
          stockQuantity: 50,
          rating: 4.5,
          reviewCount: 128,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
        ProductModel(
          id: 'fallback-2',
          title: 'Smartphone Case',
          description: 'Durable protective case for smartphones',
          price: 1999.99,
          images: ImageUtils.getPlaceholderImages(1),
          category: 'Electronics',
          size: 'Large',
          isAvailable: true,
          stockQuantity: 100,
          rating: 4.2,
          reviewCount: 89,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
        ProductModel(
          id: 'fallback-3',
          title: 'Running Shoes',
          description: 'Comfortable running shoes for athletes',
          price: 7999.99,
          images: ImageUtils.getPlaceholderImages(1),
          category: 'Sports',
          size: '9',
          isAvailable: true,
          stockQuantity: 30,
          rating: 4.7,
          reviewCount: 156,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
        ProductModel(
          id: 'fallback-4',
          title: 'Coffee Mug',
          description: 'Ceramic coffee mug with beautiful design',
          price: 1299.99,
          images: ImageUtils.getPlaceholderImages(1),
          category: 'Home',
          size: '350ml',
          isAvailable: true,
          stockQuantity: 75,
          rating: 4.0,
          reviewCount: 42,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      ];
      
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
      final docRef = await FirebaseService.productsCollection.add(product.toMap());
      print('Product added with ID: ${docRef.id}');
      await loadProducts(adminView: true);
      return true;
    } catch (e) {
      print('Error adding product: $e');
      _error = e.toString();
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
      _error = e.toString();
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
      _error = e.toString();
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
