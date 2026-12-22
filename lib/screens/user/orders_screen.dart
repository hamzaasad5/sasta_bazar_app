import '../../core/widgets/shop_widgets.dart';
import '../../core/routes/app_router.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/providers/order_provider.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/widgets/custom_widgets.dart';
import '../../core/widgets/product_image_widget.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({Key? key}) : super(key: key);

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  static const List<String> _statuses = [
    'all',
    'pending',
    'processing',
    'shipped',
    'delivered',
    'cancelled',
  ];
  String _selectedStatus = 'all';
  OrderProvider? _orderProvider;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProvider = context.read<AuthProvider>();
      if (authProvider.currentUser != null) {
        _orderProvider = context.read<OrderProvider>();
        _orderProvider!.listenUserOrders(authProvider.currentUser!.uid);
      }
    });
  }

  @override
  void dispose() {
    _orderProvider?.stopListeningUserOrders();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      // Orders can replace checkout in the router. Don't let Android Back
      // pop the root shell and close the app; return to the user's profile.
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) context.go(AppRoutesConst.profile);
      },
      child: Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppTheme.backgroundColor,
        elevation: 0,
        title: const Text(
          'My Orders',
          style: TextStyle(color: Colors.white),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.go(AppRoutesConst.profile),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: () {
              final authProvider = context.read<AuthProvider>();
              if (authProvider.currentUser != null) {
                context
                    .read<OrderProvider>()
                    .loadUserOrders(authProvider.currentUser!.uid);
              }
            },
          ),
        ],
      ),
      body: Consumer<OrderProvider>(
        builder: (context, orderProvider, child) {
          if (orderProvider.isLoading) {
            return const Center(child: LoadingWidget());
          }

          if (orderProvider.error != null)
            return ShopEmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'Orders could not load',
                message: orderProvider.error!,
                onAction: () {
                  final uid = context.read<AuthProvider>().currentUser?.uid;
                  if (uid != null) orderProvider.loadUserOrders(uid);
                });

          final orders = _getFilteredOrders(orderProvider);

          return Column(
            children: [
              // Status tabs stay available even when the selected status has
              // no orders, so customers can move between every lifecycle step.
              Container(
                height: 62,
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: [
                    for (final status in _statuses) ...[
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        status,
                        _statusLabel(status),
                        _statusCount(orderProvider.userOrders, status),
                      ),
                    ],
                    const SizedBox(width: 8),
                  ]),
                ),
              ),

              // Orders List
              Expanded(
                child: orders.isEmpty
                    ? _emptyStatusState()
                    : RefreshIndicator(
                  onRefresh: () async {
                    final authProvider = context.read<AuthProvider>();
                    if (authProvider.currentUser != null) {
                      await context
                          .read<OrderProvider>()
                          .loadUserOrders(authProvider.currentUser!.uid);
                    }
                  },
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: orders.length,
                    itemBuilder: (context, index) {
                      final order = orders[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: [
                            // Order Header
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.grey[900],
                                borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(12)),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Order #${orders.indexOf(order) + 1}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        _formatDate(order.createdAt),
                                        style: const TextStyle(
                                            color: Colors.grey, fontSize: 12),
                                      ),
                                    ],
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: _getStatusColor(order.status)
                                          .withValues(alpha: .14),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: _getStatusColor(order.status)
                                            .withValues(alpha: .35),
                                      ),
                                    ),
                                    child: Text(
                                      _getStatusText(order.status),
                                      style: TextStyle(
                                        color: _getStatusColor(order.status),
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Order Items
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                children: [
                                  ...order.items.take(3).map((item) => Padding(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 4),
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 40,
                                              height: 40,
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                                color: Colors.grey[900],
                                              ),
                                              child: ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                                child: item
                                                        .productImage.isNotEmpty
                                                    ? ProductImageWidget(
                                                        imageUrl:
                                                            item.productImage,
                                                        width: 40,
                                                        height: 40,
                                                        fit: BoxFit.contain,
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(8),
                                                      )
                                                    : const Center(
                                                        child: Icon(Icons.image,
                                                            color: Colors.grey,
                                                            size: 20),
                                                      ),
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    item.productTitle ??
                                                        'Product',
                                                    style: const TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                    ),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                  Text(
                                                    'Qty: ${item.quantity}',
                                                    style: const TextStyle(
                                                        color: Colors.grey,
                                                        fontSize: 12),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Text(
                                              '\$${(item.price * item.quantity).toStringAsFixed(2)}',
                                              style: const TextStyle(
                                                color: AppTheme.primaryColor,
                                                fontSize: 14,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                      )),
                                  if (order.items.length > 3)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 8),
                                      child: Text(
                                        '+${order.items.length - 3} more items',
                                        style: const TextStyle(
                                            color: Colors.grey, fontSize: 12),
                                      ),
                                    ),
                                ],
                              ),
                            ),

                            // Order Footer
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.grey[900],
                                borderRadius: const BorderRadius.vertical(
                                    bottom: Radius.circular(12)),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Total',
                                        style: TextStyle(
                                            color: Colors.grey, fontSize: 12),
                                      ),
                                      Text(
                                        '₨${order.totalAmount.toStringAsFixed(2)}',
                                        style: const TextStyle(
                                          color: AppTheme.primaryColor,
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Row(
                                    children: [
                                      TextButton(
                                        onPressed: () {
                                          _showOrderDetails(order, index);
                                        },
                                        child: const Text(
                                          'View Details',
                                          style: TextStyle(
                                              color: AppTheme.primaryColor),
                                        ),
                                      ),
                                      if (order.status
                                              .trim()
                                              .toLowerCase() ==
                                          'delivered')
                                        TextButton(
                                          onPressed: () {
                                            // TODO: Implement review functionality
                                          },
                                          child: const Text(
                                            'Review',
                                            style:
                                                TextStyle(color: Colors.green),
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          );
        },
      ),
      ),
    );
  }

  Widget _buildFilterChip(String status, String label, int count) {
    final isSelected = _selectedStatus == status;
    return Padding(
      padding: const EdgeInsets.only(right: 2),
      child: ChoiceChip(
        selected: isSelected,
        showCheckmark: false,
        onSelected: (_) => setState(() => _selectedStatus = status),
        selectedColor: AppTheme.primaryColor,
        backgroundColor: AppTheme.surfaceColor,
        side: BorderSide(
            color: isSelected ? AppTheme.primaryColor : Colors.white12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        label: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(label),
          const SizedBox(width: 7),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: isSelected
                  ? Colors.black.withValues(alpha: .12)
                  : Colors.white.withValues(alpha: .09),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text('$count', style: const TextStyle(fontSize: 10)),
          ),
        ]),
        labelStyle: TextStyle(
          color: isSelected ? Colors.black : Colors.white70,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _emptyStatusState() => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(
              _selectedStatus == 'all'
                  ? Icons.receipt_long_outlined
                  : Icons.inventory_2_outlined,
              size: 62,
              color: AppTheme.primaryColor.withValues(alpha: .8),
            ),
            const SizedBox(height: 14),
            Text(
              _selectedStatus == 'all'
                  ? 'No orders yet'
                  : 'No ${_statusLabel(_selectedStatus).toLowerCase()} orders',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 7),
            Text(
              _selectedStatus == 'all'
                  ? 'Your purchases and their progress will appear here.'
                  : 'Orders will appear here when they reach this status.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: AppTheme.textSecondaryColor, fontSize: 13),
            ),
            if (_selectedStatus != 'all') ...[
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: () => setState(() => _selectedStatus = 'all'),
                icon: const Icon(Icons.list_alt_rounded),
                label: const Text('View all orders'),
              ),
            ],
          ]),
        ),
      );

  String _statusLabel(String status) => switch (status) {
        'all' => 'All',
        'pending' => 'Pending',
        'processing' || 'processed' => 'Processing',
        'shipped' => 'Shipped',
        'delivered' || 'completed' => 'Delivered',
        'cancelled' => 'Cancelled',
        _ => 'Other',
      };

  int _statusCount(List<dynamic> orders, String status) =>
      status == 'all'
          ? orders.length
          : orders.where((order) {
              final orderStatus = order.status.toString().trim().toLowerCase();
              if (status == 'processing') {
                return orderStatus == 'processing' || orderStatus == 'processed';
              }
              if (status == 'delivered') {
                return orderStatus == 'delivered' || orderStatus == 'completed';
              }
              return orderStatus == status;
            }).length;

  List<dynamic> _getFilteredOrders(OrderProvider orderProvider) {
    if (_selectedStatus == 'all') {
      return orderProvider.userOrders;
    }
    return orderProvider.userOrders
        .where((order) {
          final status = order.status.toString().trim().toLowerCase();
          if (_selectedStatus == 'processing') {
            return status == 'processing' || status == 'processed';
          }
          if (_selectedStatus == 'delivered') {
            return status == 'delivered' || status == 'completed';
          }
          return status == _selectedStatus;
        })
        .toList();
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Unknown date';
    return '${date.day}/${date.month}/${date.year}';
  }

  Color _getStatusColor(String status) {
    switch (status.trim().toLowerCase()) {
      case 'pending':
        return Colors.orange;
      case 'processing':
      case 'processed':
        return Colors.blue;
      case 'shipped':
        return Colors.purple;
      case 'delivered':
      case 'completed':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _getStatusText(String status) {
    switch (status.trim().toLowerCase()) {
      case 'pending':
        return 'Pending';
      case 'processing':
      case 'processed':
        return 'Processing';
      case 'shipped':
        return 'Shipped';
      case 'delivered':
      case 'completed':
        return 'Delivered';
      case 'cancelled':
        return 'Cancelled';
      default:
        return 'Unknown';
    }
  }

  void _showOrderDetails(dynamic order, int orderIndex) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceColor,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.8,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Order #${orderIndex + 1}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Order Status
              Row(
                children: [
                  const Text('Status: ', style: TextStyle(color: Colors.grey)),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: _getStatusColor(order.status),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _getStatusText(order.status),
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Shipping Address
              const Text(
                'Shipping Address',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                order.shippingAddress ?? 'No address provided',
                style: const TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 16),

              // Payment Method
              Row(
                children: [
                  const Text('Payment: ', style: TextStyle(color: Colors.grey)),
                  Text(
                    order.paymentMethod == 'cod'
                        ? 'Cash on Delivery'
                        : 'Manual Payment',
                    style: const TextStyle(color: Colors.white),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Order Items
              const Text(
                'Order Items',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ...order.items.map((item) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${item.productTitle} x${item.quantity}',
                            style: const TextStyle(color: Colors.grey),
                          ),
                        ),
                        Text(
                          '\$${(item.price * item.quantity).toStringAsFixed(2)}',
                          style: const TextStyle(
                              color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  )),
              const Divider(color: Colors.grey, height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total:',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold)),
                  Text(
                    '₨${order.totalAmount.toStringAsFixed(2)}',
                    style: const TextStyle(
                        color: AppTheme.primaryColor,
                        fontSize: 20,
                        fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
