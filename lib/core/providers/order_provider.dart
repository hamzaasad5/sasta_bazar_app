import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/order_model.dart';
import '../services/firebase_service.dart';
import '../services/data_status.dart';
import '../utils/order_analytics.dart';

class OrderProvider extends SafeChangeNotifier {
  List<OrderModel> _orders = [];
  List<OrderModel> _userOrders = [];
  bool _isLoading = false;
  String? _error;
  StreamSubscription? _ordersSubscription;
  StreamSubscription? _userOrdersSubscription;

  List<OrderModel> get orders => _orders;
  List<OrderModel> get userOrders => _userOrders;
  bool get isLoading => _isLoading;
  String? get error => _error;

  OrderProvider();

  @override
  void dispose() {
    _ordersSubscription?.cancel();
    _userOrdersSubscription?.cancel();
    super.dispose();
  }

  void listenOrders() {
    _ordersSubscription?.cancel();
    _isLoading = true;
    _error = null;
    notifyListeners();
    _ordersSubscription = FirebaseService.ordersCollection
        .snapshots()
        .listen((snapshot) {
      _orders = snapshot.docs
          .map((doc) => OrderModel.fromFirestore(doc))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      _isLoading = false;
      _error = null;
      notifyListeners();
    }, onError: (Object error) {
      _isLoading = false;
      _error = dataErrorMessage(error);
      notifyListeners();
    });
  }

  void stopListeningOrders() {
    _ordersSubscription?.cancel();
    _ordersSubscription = null;
  }

  void listenUserOrders(String userId) {
    _userOrdersSubscription?.cancel();
    _isLoading = true;
    _error = null;
    notifyListeners();
    _userOrdersSubscription = FirebaseService.ordersCollection
        .where('userId', isEqualTo: userId)
        .snapshots()
        .listen((snapshot) {
      _userOrders = snapshot.docs
          .map((doc) => OrderModel.fromFirestore(doc))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      _isLoading = false;
      _error = null;
      notifyListeners();
    }, onError: (Object error) {
      _isLoading = false;
      _error = dataErrorMessage(error);
      notifyListeners();
    });
  }

  void stopListeningUserOrders() {
    _userOrdersSubscription?.cancel();
    _userOrdersSubscription = null;
  }

  Future<void> loadOrders() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final snapshot = await FirebaseService.ordersCollection
          .orderBy('createdAt', descending: true)
          .get()
          .timeout(dataReadTimeout);

      _orders =
          snapshot.docs.map((doc) => OrderModel.fromFirestore(doc)).toList();

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = dataErrorMessage(e);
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
          .get()
          .timeout(dataReadTimeout);

      print('Found ${snapshot.docs.length} orders for user');
      _userOrders =
          snapshot.docs.map((doc) => OrderModel.fromFirestore(doc)).toList();

      // Sort in memory instead of using orderBy
      _userOrders.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      print('Error loading user orders: $e');
      _error = dataErrorMessage(e);
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createOrder(OrderModel order) async {
    try {
      print('Creating order for user: ${order.userId}');
      final docRef = await FirebaseService.ordersCollection.add(order.toMap());
      print('Order created with ID: ${docRef.id}');

      // Refresh only this user; customer accounts cannot list all orders.
      if (order.userId.isNotEmpty) {
        await loadUserOrders(order.userId);
      }
      return true;
    } catch (e) {
      print('Error creating order: $e');
      _error = dataErrorMessage(e);
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateOrderStatus(String orderId, String status) async {
    final normalizedStatus = status.trim().toLowerCase();
    try {
      final updates = <String, dynamic>{
        'status': normalizedStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (normalizedStatus == 'delivered' || normalizedStatus == 'completed') {
        updates['deliveredAt'] = FieldValue.serverTimestamp();
      }
      await FirebaseService.ordersCollection.doc(orderId).update(updates);

      // Update visible admin/customer lists immediately. Firestore listeners
      // then reconcile these values with the server for every signed-in view.
      final now = DateTime.now();
      OrderModel update(OrderModel order) => order.id == orderId
          ? order.copyWith(
              status: normalizedStatus,
              updatedAt: now,
              deliveredAt: normalizedStatus == 'delivered' ||
                      normalizedStatus == 'completed'
                  ? now
                  : order.deliveredAt,
            )
          : order;
      _orders = _orders.map(update).toList();
      _userOrders = _userOrders.map(update).toList();
      _error = null;
      notifyListeners();
      return true;
    } catch (e) {
      _error = dataErrorMessage(e);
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
      _error = dataErrorMessage(e);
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
    return OrderAnalytics.revenue(_orders);
  }

  double getSalesByPeriod(DateTime start, DateTime end) {
    return OrderAnalytics.revenue(
      _orders,
      period: OrderPeriod(label: 'Custom', start: start, end: end),
    );
  }

  int getOrderCountByStatus(String status) {
    return _orders.where((order) => order.status == status).length;
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
