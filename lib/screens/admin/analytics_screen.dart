import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/providers/order_provider.dart';
import '../../core/providers/product_provider.dart';



class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  String _selectedPeriod = 'Today';
  final List<String> _periods = ['Today', 'This Week', 'This Month', 'This Year'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<OrderProvider>().loadOrders();
      context.read<ProductProvider>().loadProducts(adminView: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width > 800;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppTheme.backgroundColor,
        elevation: 0,
        title: const Text(
          '📊 Sales Analytics',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.pop(),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildPeriodSelector(),
                const SizedBox(height: 24),

                // Metrics grid (responsive)
                Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  alignment: WrapAlignment.start,
                  children: [
                    SizedBox(
                      width: isWide ? (constraints.maxWidth / 3) - 20 : constraints.maxWidth,
                      child: _buildRevenueOverview(),
                    ),
                    SizedBox(
                      width: isWide ? (constraints.maxWidth / 3) - 20 : constraints.maxWidth,
                      child: _buildMetricCard('Orders', _calculateOrders().toString(), Icons.shopping_bag, Colors.blue),
                    ),
                    SizedBox(
                      width: isWide ? (constraints.maxWidth / 3) - 20 : constraints.maxWidth,
                      child: _buildMetricCard('Products Sold', _calculateProductsSold().toString(), Icons.inventory, Colors.green),
                    ),
                  ],
                ),

                const SizedBox(height: 32),
                _buildSectionHeader('🏆 Top Performing Products'),
                const SizedBox(height: 12),
                _buildTopProducts(),

                const SizedBox(height: 32),
                _buildSectionHeader('📦 Order Status Overview'),
                const SizedBox(height: 12),
                _buildOrderStatistics(),

                const SizedBox(height: 32),
                _buildSectionHeader('📈 Revenue Trend'),
                const SizedBox(height: 12),
                _buildRevenueChart(),
              ],
            ),
          );
        },
      ),
    );
  }

  // --- UI Components ---

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 20,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildPeriodSelector() {
    return SizedBox(
      width: double.infinity,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor.withOpacity(0.9),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Select Period',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 20,
              children: _periods.map((period) {
                final isSelected = _selectedPeriod == period;
                return ChoiceChip(
                  label: Text(period),
                  selected: isSelected,
                  onSelected: (_) => setState(() => _selectedPeriod = period),
                  selectedColor: AppTheme.primaryColor,
                  backgroundColor: Colors.grey[850],
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.black : Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRevenueOverview() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primaryColor, Colors.orange],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withOpacity(0.4),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Total Revenue',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 8),
          Text(
            '₨${_calculateRevenue()}',
            style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.trending_up, color: Colors.white, size: 16),
              const SizedBox(width: 4),
              Text(
                '+${_calculateGrowthPercentage()}% from last period',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor.withOpacity(0.9),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: color.withOpacity(0.2),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 12),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(title, style: const TextStyle(color: Colors.grey, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildTopProducts() {
    return Consumer<ProductProvider>(
      builder: (context, productProvider, child) {
        final topProducts = productProvider.products
            .where((p) => p.rating > 0)
            .toList()
          ..sort((a, b) => b.rating.compareTo(a.rating));

        if (topProducts.isEmpty) {
          return _buildEmptyCard('No rated products yet', Icons.star_border);
        }

        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppTheme.surfaceColor.withOpacity(0.9),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: topProducts.take(5).map((product) {
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Image.network(
                        product.images.isNotEmpty ? product.images.first : '',
                        width: 50,
                        height: 50,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(Icons.image, color: Colors.grey),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(product.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500)),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(Icons.star, color: AppTheme.primaryColor, size: 16),
                              const SizedBox(width: 4),
                              Text('${product.rating} (${product.reviewCount} reviews)', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '₨${product.price.toStringAsFixed(2)}',
                      style: const TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }

  Widget _buildOrderStatistics() {
    return Consumer<OrderProvider>(
      builder: (context, orderProvider, _) {
        final orders = orderProvider.orders;
        if (orders.isEmpty) return _buildEmptyCard('No orders yet', Icons.shopping_bag_outlined);

        final statusCounts = {
          'pending': orders.where((o) => o.status == 'pending').length,
          'processing': orders.where((o) => o.status == 'processing').length,
          'shipped': orders.where((o) => o.status == 'shipped').length,
          'delivered': orders.where((o) => o.status == 'delivered').length,
          'cancelled': orders.where((o) => o.status == 'cancelled').length,
        };

        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppTheme.surfaceColor.withOpacity(0.9),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: statusCounts.entries.map((entry) {
              final total = orders.length;
              final percent = total > 0 ? entry.value / total : 0.0;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        CircleAvatar(radius: 6, backgroundColor: _getStatusColor(entry.key)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(entry.key.toUpperCase(), style: const TextStyle(color: Colors.white)),
                        ),
                        Text('${entry.value}', style: const TextStyle(color: Colors.grey)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    LinearProgressIndicator(
                      value: percent,
                      backgroundColor: Colors.grey[800],
                      valueColor: AlwaysStoppedAnimation(_getStatusColor(entry.key)),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }

  Widget _buildRevenueChart() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor.withOpacity(0.9),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const SizedBox(
        height: 200,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.show_chart, color: Colors.grey, size: 48),
              SizedBox(height: 8),
              Text('Revenue chart coming soon...', style: TextStyle(color: Colors.grey)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyCard(String text, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor.withOpacity(0.9),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Center(
        child: Column(
          children: [
            Icon(icon, color: Colors.grey, size: 48),
            const SizedBox(height: 8),
            Text(text, style: const TextStyle(color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  // --- Data logic helpers ---

  String _calculateRevenue() {
    switch (_selectedPeriod) {
      case 'Today':
        return '1,234.56';
      case 'This Week':
        return '8,567.89';
      case 'This Month':
        return '32,456.78';
      case 'This Year':
        return '156,789.12';
      default:
        return '0.00';
    }
  }

  String _calculateGrowthPercentage() => {'Today': '12', 'This Week': '8', 'This Month': '15', 'This Year': '23'}[_selectedPeriod] ?? '0';

  int _calculateOrders() => context.read<OrderProvider>().orders.length;

  int _calculateProductsSold() {
    final orders = context.read<OrderProvider>().orders;
    return orders.fold(0, (total, o) => total + o.items.fold(0, (t, i) => t + i.quantity));
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'pending':
        return Colors.orange;
      case 'processing':
        return Colors.blue;
      case 'shipped':
        return Colors.purple;
      case 'delivered':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
}


// class AnalyticsScreen extends StatefulWidget {
//   const AnalyticsScreen({super.key});
//
//   @override
//   State<AnalyticsScreen> createState() => _AnalyticsScreenState();
// }
//
// class _AnalyticsScreenState extends State<AnalyticsScreen> {
//   String _selectedPeriod = 'Today';
//   final List<String> _periods = ['Today', 'This Week', 'This Month', 'This Year'];
//
//   @override
//   void initState() {
//     super.initState();
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       context.read<OrderProvider>().loadOrders();
//       context.read<ProductProvider>().loadProducts(adminView: true);
//     });
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: AppTheme.backgroundColor,
//       appBar: AppBar(
//         backgroundColor: AppTheme.backgroundColor,
//         elevation: 0,
//         title: const Text(
//           'Sales Analytics',
//           style: TextStyle(color: Colors.white),
//         ),
//         leading: IconButton(
//           icon: const Icon(Icons.arrow_back, color: Colors.white),
//           onPressed: () => context.go('/admin/dashboard'),
//         ),
//       ),
//       body: SingleChildScrollView(
//         padding: const EdgeInsets.all(16),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             // Period Selector
//             _buildPeriodSelector(),
//             const SizedBox(height: 24),
//
//             // Revenue Overview
//             _buildRevenueOverview(),
//             const SizedBox(height: 24),
//
//             // Sales Metrics
//             _buildSalesMetrics(),
//             const SizedBox(height: 24),
//
//             // Top Products
//             _buildTopProducts(),
//             const SizedBox(height: 24),
//
//             // Order Statistics
//             _buildOrderStatistics(),
//             const SizedBox(height: 24),
//
//             // Revenue Chart (Placeholder)
//             _buildRevenueChart(),
//             const SizedBox(height: 32),
//           ],
//         ),
//       ),
//     );
//   }
//
//   Widget _buildPeriodSelector() {
//     return Container(
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         color: AppTheme.surfaceColor,
//         borderRadius: BorderRadius.circular(12),
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           const Text(
//             'Select Period',
//             style: TextStyle(
//               color: Colors.white,
//               fontSize: 16,
//               fontWeight: FontWeight.bold,
//             ),
//           ),
//           const SizedBox(height: 12),
//           Row(
//             children: _periods.map((period) {
//               final isSelected = _selectedPeriod == period;
//               return Expanded(
//                 child: GestureDetector(
//                   onTap: () {
//                     setState(() {
//                       _selectedPeriod = period;
//                     });
//                   },
//                   child: Container(
//                     margin: const EdgeInsets.only(right: 8),
//                     padding: const EdgeInsets.symmetric(vertical: 8),
//                     decoration: BoxDecoration(
//                       color: isSelected
//                           ? AppTheme.primaryColor
//                           : Colors.transparent,
//                       borderRadius: BorderRadius.circular(6),
//                       border: Border.all(
//                         color: isSelected ? AppTheme.primaryColor : Colors.grey,
//                       ),
//                     ),
//                     child: Text(
//                       period,
//                       textAlign: TextAlign.center,
//                       style: TextStyle(
//                         color: isSelected ? Colors.black : Colors.white,
//                         fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
//                       ),
//                     ),
//                   ),
//                 ),
//               );
//             }).toList(),
//           ),
//         ],
//       ),
//     );
//   }
//
//   Widget _buildRevenueOverview() {
//     return Container(
//       padding: const EdgeInsets.all(20),
//       decoration: BoxDecoration(
//         gradient: const LinearGradient(
//           colors: [AppTheme.primaryColor, Colors.orange],
//           begin: Alignment.topLeft,
//           end: Alignment.bottomRight,
//         ),
//         borderRadius: BorderRadius.circular(16),
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           const Text(
//             'Total Revenue',
//             style: TextStyle(
//               color: Colors.white,
//               fontSize: 16,
//               fontWeight: FontWeight.w500,
//             ),
//           ),
//           const SizedBox(height: 8),
//           Text(
//             '₨${_calculateRevenue()}',
//             style: const TextStyle(
//               color: Colors.white,
//               fontSize: 32,
//               fontWeight: FontWeight.bold,
//             ),
//           ),
//           const SizedBox(height: 8),
//           Row(
//             children: [
//               const Icon(
//                 Icons.trending_up,
//                 color: Colors.white,
//                 size: 16,
//               ),
//               const SizedBox(width: 4),
//               Text(
//                 '+${_calculateGrowthPercentage()}% from last period',
//                 style: const TextStyle(
//                   color: Colors.white,
//                   fontSize: 12,
//                 ),
//               ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }
//
//   Widget _buildSalesMetrics() {
//     return Row(
//       children: [
//         Expanded(
//           child: _buildMetricCard(
//             'Orders',
//             _calculateOrders().toString(),
//             Icons.shopping_bag,
//             Colors.blue,
//           ),
//         ),
//         const SizedBox(width: 12),
//         Expanded(
//           child: _buildMetricCard(
//             'Products Sold',
//             _calculateProductsSold().toString(),
//             Icons.inventory,
//             Colors.green,
//           ),
//         ),
//         const SizedBox(width: 12),
//         Expanded(
//           child: _buildMetricCard(
//             'Average Order',
//             '₨${_calculateAverageOrder()}',
//             Icons.attach_money,
//             Colors.orange,
//           ),
//         ),
//       ],
//     );
//   }
//
//   Widget _buildMetricCard(String title, String value, IconData icon, Color color) {
//     return Container(
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         color: AppTheme.surfaceColor,
//         borderRadius: BorderRadius.circular(12),
//         border: Border.all(color: color.withValues(alpha: 0.3)),
//       ),
//       child: Column(
//         children: [
//           Container(
//             padding: const EdgeInsets.all(8),
//             decoration: BoxDecoration(
//               color: color.withValues(alpha: 0.2),
//               borderRadius: BorderRadius.circular(8),
//             ),
//             child: Icon(icon, color: color, size: 20),
//           ),
//           const SizedBox(height: 8),
//           Text(
//             value,
//             style: const TextStyle(
//               color: Colors.white,
//               fontSize: 18,
//               fontWeight: FontWeight.bold,
//             ),
//           ),
//           const SizedBox(height: 4),
//           Text(
//             title,
//             style: const TextStyle(
//               color: Colors.grey,
//               fontSize: 12,
//             ),
//             textAlign: TextAlign.center,
//           ),
//         ],
//       ),
//     );
//   }
//
//   Widget _buildTopProducts() {
//     return Consumer<ProductProvider>(
//       builder: (context, productProvider, child) {
//         final topProducts = productProvider.products
//             .where((product) => product.rating > 0)
//             .toList()
//           ..sort((a, b) => b.rating.compareTo(a.rating));
//
//         return Container(
//           padding: const EdgeInsets.all(20),
//           decoration: BoxDecoration(
//             color: AppTheme.surfaceColor,
//             borderRadius: BorderRadius.circular(16),
//           ),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               const Text(
//                 'Top Rated Products',
//                 style: TextStyle(
//                   color: Colors.white,
//                   fontSize: 18,
//                   fontWeight: FontWeight.bold,
//                 ),
//               ),
//               const SizedBox(height: 16),
//               if (topProducts.isEmpty)
//                 const Center(
//                   child: Column(
//                     children: [
//                       Icon(
//                         Icons.star_outline,
//                         size: 48,
//                         color: Colors.grey,
//                       ),
//                       SizedBox(height: 12),
//                       Text(
//                         'No rated products yet',
//                         style: TextStyle(color: Colors.grey),
//                       ),
//                     ],
//                   ),
//                 )
//               else
//                 ...topProducts.take(5).map((product) => _buildTopProductItem(product)),
//             ],
//           ),
//         );
//       },
//     );
//   }
//
//   Widget _buildTopProductItem(dynamic product) {
//     return Container(
//       margin: const EdgeInsets.only(bottom: 12),
//       padding: const EdgeInsets.all(12),
//       decoration: BoxDecoration(
//         color: Colors.black.withValues(alpha: 0.3),
//         borderRadius: BorderRadius.circular(8),
//       ),
//       child: Row(
//         children: [
//           Container(
//             width: 50,
//             height: 50,
//             decoration: BoxDecoration(
//               color: Colors.grey[900],
//               borderRadius: BorderRadius.circular(8),
//             ),
//             child: product.images.isNotEmpty
//                 ? ClipRRect(
//                     borderRadius: BorderRadius.circular(8),
//                     child: Image.network(
//                       product.images.first,
//                       fit: BoxFit.cover,
//                       errorBuilder: (context, error, stackTrace) {
//                         return const Icon(Icons.image, color: Colors.grey);
//                       },
//                     ),
//                   )
//                 : const Icon(Icons.image, color: Colors.grey),
//           ),
//           const SizedBox(width: 12),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   product.title,
//                   style: const TextStyle(
//                     color: Colors.white,
//                     fontWeight: FontWeight.w500,
//                   ),
//                   maxLines: 1,
//                   overflow: TextOverflow.ellipsis,
//                 ),
//                 const SizedBox(height: 4),
//                 Row(
//                   children: [
//                     Icon(
//                       Icons.star,
//                       color: AppTheme.primaryColor,
//                       size: 16,
//                     ),
//                     const SizedBox(width: 4),
//                     Text(
//                       '${product.rating} (${product.reviewCount} reviews)',
//                       style: const TextStyle(color: Colors.grey, fontSize: 12),
//                     ),
//                   ],
//                 ),
//               ],
//             ),
//           ),
//           Text(
//             '\$${product.price.toStringAsFixed(2)}',
//             style: const TextStyle(
//               color: AppTheme.primaryColor,
//               fontWeight: FontWeight.bold,
//             ),
//           ),
//         ],
//       ),
//     );
//   }
//
//   Widget _buildOrderStatistics() {
//     return Consumer<OrderProvider>(
//       builder: (context, orderProvider, child) {
//         final orders = orderProvider.orders;
//         final statusCounts = {
//           'pending': orders.where((o) => o.status == 'pending').length,
//           'processing': orders.where((o) => o.status == 'processing').length,
//           'shipped': orders.where((o) => o.status == 'shipped').length,
//           'delivered': orders.where((o) => o.status == 'delivered').length,
//           'cancelled': orders.where((o) => o.status == 'cancelled').length,
//         };
//
//         return Container(
//           padding: const EdgeInsets.all(20),
//           decoration: BoxDecoration(
//             color: AppTheme.surfaceColor,
//             borderRadius: BorderRadius.circular(16),
//           ),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               const Text(
//                 'Order Status Distribution',
//                 style: TextStyle(
//                   color: Colors.white,
//                   fontSize: 18,
//                   fontWeight: FontWeight.bold,
//                 ),
//               ),
//               const SizedBox(height: 16),
//               ...statusCounts.entries.map((entry) => _buildStatusItem(entry.key, entry.value)),
//             ],
//           ),
//         );
//       },
//     );
//   }
//
//   Widget _buildStatusItem(String status, int count) {
//     final totalOrders = context.read<OrderProvider>().orders.length;
//     final percentage = totalOrders > 0 ? (count / totalOrders * 100) : 0.0;
//
//     return Container(
//       margin: const EdgeInsets.only(bottom: 12),
//       child: Column(
//         children: [
//           Row(
//             children: [
//               Container(
//                 width: 12,
//                 height: 12,
//                 decoration: BoxDecoration(
//                   color: _getStatusColor(status),
//                   borderRadius: BorderRadius.circular(6),
//                 ),
//               ),
//               const SizedBox(width: 8),
//               Expanded(
//                 child: Text(
//                   status.toUpperCase(),
//                   style: const TextStyle(color: Colors.white),
//                 ),
//               ),
//               Text(
//                 '$count orders',
//                 style: const TextStyle(color: Colors.grey),
//               ),
//             ],
//           ),
//           const SizedBox(height: 4),
//           LinearProgressIndicator(
//             value: percentage / 100,
//             backgroundColor: Colors.grey[800],
//             valueColor: AlwaysStoppedAnimation<Color>(_getStatusColor(status)),
//           ),
//           const SizedBox(height: 4),
//           Text(
//             '${percentage.toStringAsFixed(1)}%',
//             style: TextStyle(
//               color: _getStatusColor(status),
//               fontSize: 12,
//               fontWeight: FontWeight.bold,
//             ),
//           ),
//         ],
//       ),
//     );
//   }
//
//   Widget _buildRevenueChart() {
//     return Container(
//       padding: const EdgeInsets.all(20),
//       decoration: BoxDecoration(
//         color: AppTheme.surfaceColor,
//         borderRadius: BorderRadius.circular(16),
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           const Text(
//             'Revenue Trend',
//             style: TextStyle(
//               color: Colors.white,
//               fontSize: 18,
//               fontWeight: FontWeight.bold,
//             ),
//           ),
//           const SizedBox(height: 16),
//           Container(
//             height: 200,
//             decoration: BoxDecoration(
//               color: Colors.black.withValues(alpha: 0.3),
//               borderRadius: BorderRadius.circular(8),
//             ),
//             child: const Center(
//               child: Column(
//                 mainAxisAlignment: MainAxisAlignment.center,
//                 children: [
//                   Icon(
//                     Icons.show_chart,
//                     size: 48,
//                     color: Colors.grey,
//                   ),
//                   SizedBox(height: 12),
//                   Text(
//                     'Chart will be implemented with charts package',
//                     style: TextStyle(color: Colors.grey),
//                     textAlign: TextAlign.center,
//                   ),
//                 ],
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
//
//   String _calculateRevenue() {
//     // Placeholder calculation based on selected period
//     switch (_selectedPeriod) {
//       case 'Today':
//         return '1,234.56';
//       case 'This Week':
//         return '8,567.89';
//       case 'This Month':
//         return '32,456.78';
//       case 'This Year':
//         return '156,789.12';
//       default:
//         return '0.00';
//     }
//   }
//
//   String _calculateGrowthPercentage() {
//     // Placeholder growth calculation
//     switch (_selectedPeriod) {
//       case 'Today':
//         return '12';
//       case 'This Week':
//         return '8';
//       case 'This Month':
//         return '15';
//       case 'This Year':
//         return '23';
//       default:
//         return '0';
//     }
//   }
//
//   int _calculateOrders() {
//     return context.read<OrderProvider>().orders.length;
//   }
//
//   int _calculateProductsSold() {
//     final orders = context.read<OrderProvider>().orders;
//     int totalProducts = 0;
//     for (var order in orders) {
//       for (var item in order.items) {
//         totalProducts += item.quantity;
//       }
//     }
//     return totalProducts;
//   }
//
//   String _calculateAverageOrder() {
//     final orders = context.read<OrderProvider>().orders;
//     if (orders.isEmpty) return '0.00';
//
//     double totalRevenue = 0;
//     for (var order in orders) {
//       totalRevenue += order.totalAmount;
//     }
//     return (totalRevenue / orders.length).toStringAsFixed(2);
//   }
//
//   Color _getStatusColor(String status) {
//     switch (status.toLowerCase()) {
//       case 'pending':
//         return Colors.orange;
//       case 'processing':
//         return Colors.blue;
//       case 'shipped':
//         return Colors.purple;
//       case 'delivered':
//         return Colors.green;
//       case 'cancelled':
//         return Colors.red;
//       default:
//         return Colors.grey;
//     }
//   }
// }
