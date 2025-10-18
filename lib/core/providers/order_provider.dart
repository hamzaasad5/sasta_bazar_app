import 'package:flutter/material.dart';
import '../models/order_model.dart';
import '../services/firebase_service.dart';

class OrderProvider extends ChangeNotifier {
  List<OrderModel> _orders = [];
  List<OrderModel> _userOrders = [];
  bool _isLoading = false;
  String? _error;

  List<OrderModel> get orders => _orders;
  List<OrderModel> get userOrders => _userOrders;
  bool get isLoading => _isLoading;
  String? get error => _error;

  OrderProvider() {
    loadOrders();
  }

  Future<void> loadOrders() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final snapshot = await FirebaseService.ordersCollection
          .orderBy('createdAt', descending: true)
          .get();

      _orders = snapshot.docs
          .map((doc) => OrderModel.fromFirestore(doc))
          .toList();
      
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadUserOrders(String userId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      print('Loading user orders for userId: $userId');
      final snapshot = await FirebaseService.ordersCollection
          .where('userId', isEqualTo: userId)
          .get();

      print('Found ${snapshot.docs.length} orders for user');
      _userOrders = snapshot.docs
          .map((doc) => OrderModel.fromFirestore(doc))
          .toList();
      
      // Sort in memory instead of using orderBy
      _userOrders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      print('Error loading user orders: $e');
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createOrder(OrderModel order) async {
    try {
      print('Creating order for user: ${order.userId}');
      final docRef = await FirebaseService.ordersCollection.add(order.toMap());
      print('Order created with ID: ${docRef.id}');
      
      // Reload both all orders and user orders
      await loadOrders();
      if (order.userId.isNotEmpty) {
        await loadUserOrders(order.userId);
      }
      return true;
    } catch (e) {
      print('Error creating order: $e');
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateOrderStatus(String orderId, String status) async {
    try {
      await FirebaseService.ordersCollection
          .doc(orderId)
          .update({
            'status': status,
            'updatedAt': DateTime.now(),
          });
      await loadOrders();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteOrder(String orderId) async {
    try {
      await FirebaseService.ordersCollection.doc(orderId).delete();
      await loadOrders();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  OrderModel? getOrderById(String id) {
    try {
      return _orders.firstWhere((order) => order.id == id);
    } catch (e) {
      return null;
    }
  }

  List<OrderModel> getOrdersByStatus(String status) {
    return _orders.where((order) => order.status == status).toList();
  }

  double getTotalSales() {
    return _orders
        .where((order) => order.status == 'delivered')
        .fold(0.0, (sum, order) => sum + order.totalAmount);
  }

  double getSalesByPeriod(DateTime start, DateTime end) {
    return _orders
        .where((order) => 
            order.status == 'delivered' &&
            order.createdAt.isAfter(start) &&
            order.createdAt.isBefore(end))
        .fold(0.0, (sum, order) => sum + order.totalAmount);
  }

  int getOrderCountByStatus(String status) {
    return _orders.where((order) => order.status == status).length;
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
