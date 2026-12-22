import 'package:flutter/material.dart';
import '../models/order_model.dart';
import '../models/product_model.dart';
import '../providers/settings_provider.dart';

class CartProvider extends ChangeNotifier {
  Map<String, OrderItem> _items = {};
  SettingsProvider? _settingsProvider;

  Map<String, OrderItem> get items => _items;
  List<OrderItem> get cartItems => _items.values.toList();
  int get itemCount =>
      _items.values.fold(0, (total, item) => total + item.quantity);

  double get subtotal {
    return _items.values
        .fold(0.0, (sum, item) => sum + (item.price * item.quantity));
  }

  double get shippingCost => _settingsProvider?.shippingFee ?? 10.0;
  double get tax => subtotal * (_settingsProvider?.taxRate ?? 0.1);
  double get total => subtotal + shippingCost + tax;

  void setSettingsProvider(SettingsProvider settingsProvider) {
    if (identical(_settingsProvider, settingsProvider)) return;
    _settingsProvider?.removeListener(_onSettingsChanged);
    _settingsProvider = settingsProvider;
    _settingsProvider?.addListener(_onSettingsChanged);
  }

  void _onSettingsChanged() => notifyListeners();

  @override
  void dispose() {
    _settingsProvider?.removeListener(_onSettingsChanged);
    super.dispose();
  }

  void addToCart(ProductModel product,
      [int quantity = 1, String? selectedSize]) {
    String size = selectedSize ?? product.size;
    addItem(
        product.id,
        product.title,
        product.images.isNotEmpty ? product.images.first : '',
        product.price,
        size,
        product.availableSizes,
        quantity);
  }

  void addItem(String productId, String productTitle, String productImage,
      double price, String size, List<String> availableSizes,
      [int quantity = 1]) {
    if (quantity <= 0 || !price.isFinite || price < 0) return;
    // Create a unique key that includes both product ID and size
    String cartItemKey = '$productId-$size';

    if (_items.containsKey(cartItemKey)) {
      _items.update(
        cartItemKey,
        (existingItem) => OrderItem(
          productId: existingItem.productId,
          productTitle: existingItem.productTitle,
          productImage: existingItem.productImage,
          price: existingItem.price,
          quantity: existingItem.quantity + quantity,
          size: existingItem.size,
          availableSizes: existingItem.availableSizes,
        ),
      );
    } else {
      _items.putIfAbsent(
        cartItemKey,
        () => OrderItem(
          productId: productId,
          productTitle: productTitle,
          productImage: productImage,
          price: price,
          quantity: quantity,
          size: size,
          availableSizes: availableSizes,
        ),
      );
    }
    notifyListeners();
  }

  // Find the actual key stored in the map for a given productId (and optional size)
  String? _findKey(String productId, {String? size}) {
    if (size != null) {
      final exactKey = '$productId-$size';
      return _items.containsKey(exactKey) ? exactKey : null;
    }
    try {
      return _items.keys.firstWhere((k) => k.startsWith('$productId-'));
    } catch (_) {
      return null;
    }
  }

  void removeFromCart(String productId, {String? size}) {
    final key = _findKey(productId, size: size);
    if (key != null) {
      _items.remove(key);
      notifyListeners();
    }
  }

  void updateQuantity(String productId, int quantity, {String? size}) {
    final key = _findKey(productId, size: size);
    if (key == null) return;
    if (quantity <= 0) {
      _items.remove(key);
    } else {
      _items.update(
        key,
        (existingItem) => OrderItem(
          productId: existingItem.productId,
          productTitle: existingItem.productTitle,
          productImage: existingItem.productImage,
          price: existingItem.price,
          quantity: quantity,
          size: existingItem.size,
          availableSizes: existingItem.availableSizes,
        ),
      );
    }
    notifyListeners();
  }

  void updateSize(String productId, String newSize, {String? size}) {
    final key = _findKey(productId, size: size);
    if (key == null) return;
    final item = _items[key]!;
    if (item.availableSizes.isNotEmpty &&
        !item.availableSizes.contains(newSize)) return;
    // Remove old key and insert with new key reflecting the size
    _items.remove(key);
    final newKey = '${item.productId}-$newSize';
    _items[newKey] = OrderItem(
      productId: item.productId,
      productTitle: item.productTitle,
      productImage: item.productImage,
      price: item.price,
      quantity: item.quantity + (_items[newKey]?.quantity ?? 0),
      size: newSize,
      availableSizes: item.availableSizes,
    );
    notifyListeners();
  }

  void clearCart() {
    clear();
  }

  void clear() {
    _items.clear();
    notifyListeners();
  }
}
