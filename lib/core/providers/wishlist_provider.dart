import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class WishlistProvider extends ChangeNotifier {
  List<String> _wishlistItems = [];
  bool _isLoading = false;

  List<String> get wishlistItems => _wishlistItems;
  bool get isLoading => _isLoading;

  // Check if a product is in wishlist
  bool isInWishlist(String productId) {
    return _wishlistItems.contains(productId);
  }

  // Add product to wishlist
  Future<void> addToWishlist(String productId) async {
    if (_wishlistItems.contains(productId)) return;

    _wishlistItems.add(productId);
    await _saveWishlist();
    notifyListeners();
  }

  // Remove product from wishlist
  Future<void> removeFromWishlist(String productId) async {
    _wishlistItems.remove(productId);
    await _saveWishlist();
    notifyListeners();
  }

  // Toggle wishlist status
  Future<void> toggleWishlist(String productId) async {
    if (isInWishlist(productId)) {
      await removeFromWishlist(productId);
    } else {
      await addToWishlist(productId);
    }
  }

  // Load wishlist from SharedPreferences
  Future<void> loadWishlist() async {
    _isLoading = true;
    notifyListeners();
    _wishlistItems.clear();

    try {
      final prefs = await SharedPreferences.getInstance();
      final wishlistJson = prefs.getString('wishlist');

      if (wishlistJson != null) {
        final List<dynamic> decoded = json.decode(wishlistJson);
        _wishlistItems = decoded.cast<String>();
      }
    } catch (e) {
      debugPrint('Error loading wishlist: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Save wishlist to SharedPreferences
  Future<void> _saveWishlist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final wishlistJson = json.encode(_wishlistItems);
      await prefs.setString('wishlist', wishlistJson);
    } catch (e) {
      debugPrint('Error saving wishlist: $e');
    }
  }

  // Clear all wishlist items
  Future<void> clearWishlist() async {
    _wishlistItems.clear();
    await _saveWishlist();
    notifyListeners();
  }
}
