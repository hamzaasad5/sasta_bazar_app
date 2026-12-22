import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/order_model.dart';
import '../../core/providers/order_provider.dart';
import '../../core/routes/app_navigation.dart';
import '../../core/routes/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/order_analytics.dart';
import '../../core/widgets/product_image_widget.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  static const _periods = ['Today', 'This Week', 'This Month', 'This Year'];
  String _selectedPeriod = 'Today';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<OrderProvider>().loadOrders();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppTheme.backgroundColor,
        title: const Text('Sales Analytics'),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => AppNavigation.back(
            context,
            fallback: AppRoutesConst.adminDashboard,
          ),
        ),
      ),
      body: Consumer<OrderProvider>(
        builder: (context, provider, _) {
          final currentPeriod = OrderPeriod.current(_selectedPeriod);
          final previousPeriod = currentPeriod.previous();
          final orders = provider.orders;
          final periodOrders = OrderAnalytics.inPeriod(orders, currentPeriod);
          final revenue = OrderAnalytics.revenue(orders, period: currentPeriod);
          final previousRevenue =
              OrderAnalytics.revenue(orders, period: previousPeriod);
          final growth = OrderAnalytics.growthPercent(revenue, previousRevenue);
          final deliveredItems =
              OrderAnalytics.deliveredItemCount(orders, period: currentPeriod);

          if (provider.isLoading && orders.isEmpty) {
            return const Center(
                child: CircularProgressIndicator(color: AppTheme.primaryColor));
          }

          return RefreshIndicator(
            color: AppTheme.primaryColor,
            onRefresh: provider.loadOrders,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                _buildPeriodSelector(),
                if (provider.error != null) ...[
                  const SizedBox(height: 12),
                  _buildErrorCard(provider.error!),
                ],
                const SizedBox(height: 18),
                LayoutBuilder(builder: (context, constraints) {
                  final wide = constraints.maxWidth > 760;
                  final gap = 12.0;
                  final cardWidth = wide
                      ? (constraints.maxWidth - gap * 2) / 3
                      : constraints.maxWidth;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      SizedBox(
                        width: cardWidth,
                        child: _buildRevenueCard(revenue, growth),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: _buildMetricCard(
                          'Orders placed',
                          '${periodOrders.length}',
                          Icons.shopping_bag_outlined,
                          Colors.blue,
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: _buildMetricCard(
                          'Delivered items',
                          '$deliveredItems',
                          Icons.inventory_2_outlined,
                          Colors.green,
                        ),
                      ),
                    ],
                  );
                }),
                const SizedBox(height: 28),
                _sectionTitle('Top selling products'),
                const SizedBox(height: 10),
                _buildTopProducts(orders, currentPeriod),
                const SizedBox(height: 28),
                _sectionTitle('Order status'),
                const SizedBox(height: 10),
                _buildOrderStatistics(periodOrders),
                const SizedBox(height: 28),
                _sectionTitle('Product sales trend'),
                const SizedBox(height: 10),
                _buildRevenueChart(orders, currentPeriod),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildPeriodSelector() => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withValues(alpha: .06)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Reporting period',
                style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _periods.map((period) {
                final selected = period == _selectedPeriod;
                return ChoiceChip(
                  label: Text(period),
                  selected: selected,
                  onSelected: (_) => setState(() => _selectedPeriod = period),
                  selectedColor: AppTheme.primaryColor.withValues(alpha: .2),
                  side: BorderSide(
                    color: selected ? AppTheme.primaryColor : Colors.white24,
                  ),
                  labelStyle: TextStyle(
                    color: selected ? AppTheme.primaryColor : Colors.white70,
                    fontWeight: FontWeight.w600,
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      );

  Widget _buildRevenueCard(double revenue, double? growth) {
    final isDown = growth != null && growth < 0;
    final growthText = growth == null
        ? 'New revenue'
        : '${growth > 0 ? '+' : ''}${growth.toStringAsFixed(1)}% product sales vs previous period';
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primaryColor, Colors.orange],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Delivered product sales',
              style: TextStyle(color: Colors.white70)),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              '₨${revenue.toStringAsFixed(2)}',
              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Icon(
              growth == null
                  ? Icons.fiber_new_rounded
                  : growth == 0
                      ? Icons.trending_flat_rounded
                      : isDown
                          ? Icons.trending_down_rounded
                          : Icons.trending_up_rounded,
              color: Colors.white,
              size: 17,
            ),
            const SizedBox(width: 5),
            Expanded(
              child: Text(growthText,
                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _buildMetricCard(
      String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(children: [
        CircleAvatar(
          radius: 23,
          backgroundColor: color.withValues(alpha: .16),
          child: Icon(icon, color: color),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 23,
                      fontWeight: FontWeight.w800)),
              Text(title, style: const TextStyle(color: Colors.white60)),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _buildTopProducts(List<OrderModel> orders, OrderPeriod period) {
    final totals = <String, _ProductSales>{};
    for (final order in orders) {
      if (!OrderAnalytics.isRevenueOrderInPeriod(order, period)) {
        continue;
      }
      for (final item in order.items) {
        final key = item.productId.isEmpty ? item.productTitle : item.productId;
        final sales = totals.putIfAbsent(
          key,
          () => _ProductSales(
            title: item.productTitle,
            image: item.productImage,
          ),
        );
        sales.quantity += item.quantity;
        sales.revenue += item.price * item.quantity;
      }
    }
    final products = totals.values.toList()
      ..sort((a, b) {
        final byQuantity = b.quantity.compareTo(a.quantity);
        return byQuantity != 0 ? byQuantity : b.revenue.compareTo(a.revenue);
      });
    if (products.isEmpty) {
      return _emptyCard('No delivered product sales in this period',
          Icons.inventory_2_outlined);
    }
    return _panel(
      Column(
        children: products.take(5).map((product) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: ProductImageWidget(
                  imageUrl: product.image,
                  width: 52,
                  height: 52,
                  fit: BoxFit.cover,
                  placeholder: Container(
                    width: 52,
                    height: 52,
                    color: AppTheme.cardColor,
                    child:
                        const Icon(Icons.image_outlined, color: Colors.white38),
                  ),
                  errorWidget: Container(
                    width: 52,
                    height: 52,
                    color: AppTheme.cardColor,
                    child: const Icon(Icons.image_not_supported_outlined,
                        color: Colors.white38),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(product.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text('${product.quantity} items delivered',
                        style: const TextStyle(
                            color: Colors.white60, fontSize: 12)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text('₨${product.revenue.toStringAsFixed(0)}',
                  style: const TextStyle(
                      color: AppTheme.primaryColor,
                      fontWeight: FontWeight.w700)),
            ]),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildOrderStatistics(List<OrderModel> orders) {
    if (orders.isEmpty) {
      return _emptyCard(
          'No orders placed in this period', Icons.shopping_bag_outlined);
    }
    final counts = <String, int>{
      'pending': 0,
      'processing': 0,
      'shipped': 0,
      'delivered': 0,
      'cancelled': 0,
      'other': 0,
    };
    for (final order in orders) {
      final status = order.status.trim().toLowerCase();
      final key = status == 'completed'
          ? 'delivered'
          : counts.containsKey(status)
              ? status
              : 'other';
      counts[key] = counts[key]! + 1;
    }
    return _panel(Column(
      children: counts.entries.where((entry) => entry.value > 0).map((entry) {
        final fraction = entry.value / orders.length;
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(children: [
            Row(children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                    color: _getStatusColor(entry.key), shape: BoxShape.circle),
              ),
              const SizedBox(width: 9),
              Expanded(
                  child: Text(entry.key.toUpperCase(),
                      style: const TextStyle(fontWeight: FontWeight.w600))),
              Text('${entry.value}  ·  ${(fraction * 100).toStringAsFixed(0)}%',
                  style: const TextStyle(color: Colors.white60, fontSize: 12)),
            ]),
            const SizedBox(height: 7),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                minHeight: 6,
                value: fraction,
                backgroundColor: Colors.white10,
                valueColor: AlwaysStoppedAnimation(_getStatusColor(entry.key)),
              ),
            ),
          ]),
        );
      }).toList(),
    ));
  }

  Widget _buildRevenueChart(List<OrderModel> orders, OrderPeriod period) {
    final buckets = _chartBuckets(period);
    final values = <double>[];
    for (var index = 0; index < buckets.length; index++) {
      final start = buckets[index];
      final end = index + 1 < buckets.length ? buckets[index + 1] : period.end;
      values.add(OrderAnalytics.revenue(
        orders,
        period: OrderPeriod(label: period.label, start: start, end: end),
      ));
    }
    if (values.every((value) => value == 0)) {
      return _emptyCard('No delivered revenue to chart in this period',
          Icons.show_chart_rounded);
    }
    final labelStride = switch (period.label) {
      'Today' => 4,
      'This Month' => 5,
      'This Year' => 1,
      _ => 1,
    };
    return _panel(Column(
      children: [
        SizedBox(
          height: 176,
          width: double.infinity,
          child: CustomPaint(
            painter: _RevenueTrendPainter(values),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: List.generate(buckets.length, (index) {
            final show =
                index % labelStride == 0 || index == buckets.length - 1;
            return Expanded(
              child: Text(
                show ? _bucketLabel(buckets[index], period.label) : '',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white54, fontSize: 9),
              ),
            );
          }),
        ),
      ],
    ));
  }

  List<DateTime> _chartBuckets(OrderPeriod period) {
    switch (period.label) {
      case 'Today':
        return List.generate(
          24,
          (hour) => DateTime(
              period.start.year, period.start.month, period.start.day, hour),
        );
      case 'This Week':
        return List.generate(7, (day) => period.start.add(Duration(days: day)));
      case 'This Month':
        final days = period.end.difference(period.start).inDays;
        return List.generate(
            days, (day) => period.start.add(Duration(days: day)));
      case 'This Year':
        return List.generate(
          12,
          (month) => DateTime(period.start.year, month + 1),
        );
      default:
        return [period.start];
    }
  }

  String _bucketLabel(DateTime date, String period) => switch (period) {
        'Today' => date.hour.toString().padLeft(2, '0'),
        'This Week' => _weekday(date.weekday),
        'This Month' => '${date.day}',
        'This Year' => _month(date.month),
        _ => '',
      };

  String _weekday(int day) =>
      const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][day - 1];

  String _month(int month) => const [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ][month - 1];

  Widget _sectionTitle(String title) => Text(
        title,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
      );

  Widget _panel(Widget child) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor,
          borderRadius: BorderRadius.circular(18),
        ),
        child: child,
      );

  Widget _emptyCard(String message, IconData icon) => _panel(
        SizedBox(
          height: 100,
          child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, color: Colors.white38, size: 30),
              const SizedBox(height: 7),
              Text(message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white60)),
            ]),
          ),
        ),
      );

  Widget _buildErrorCard(String error) => _panel(Row(children: [
        const Icon(Icons.cloud_off_rounded, color: Colors.orangeAccent),
        const SizedBox(width: 10),
        Expanded(
            child: Text(error,
                style: const TextStyle(color: Colors.white70), maxLines: 3)),
        IconButton(
            onPressed: () => context.read<OrderProvider>().loadOrders(),
            icon: const Icon(Icons.refresh_rounded)),
      ]));

  Color _getStatusColor(String status) => switch (status) {
        'pending' => Colors.orange,
        'processing' => Colors.blue,
        'shipped' => Colors.purple,
        'delivered' => Colors.green,
        'cancelled' => Colors.red,
        _ => Colors.grey,
      };
}

class _ProductSales {
  final String title;
  final String image;
  int quantity = 0;
  double revenue = 0;

  _ProductSales({required this.title, required this.image});
}

class _RevenueTrendPainter extends CustomPainter {
  final List<double> values;
  _RevenueTrendPainter(this.values);

  @override
  void paint(Canvas canvas, Size size) {
    const left = 4.0;
    const right = 4.0;
    const top = 8.0;
    const bottom = 8.0;
    final chartWidth = size.width - left - right;
    final chartHeight = size.height - top - bottom;
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: .08)
      ..strokeWidth = 1;
    for (var line = 0; line <= 3; line++) {
      final y = top + chartHeight * line / 3;
      canvas.drawLine(
          Offset(left, y), Offset(size.width - right, y), gridPaint);
    }
    if (values.isEmpty) return;
    final maximum = values.reduce(math.max);
    if (maximum <= 0) return;
    final step = chartWidth / values.length;
    final barWidth = math.max(2.0, step * .56);
    final barPaint = Paint()
      ..color = AppTheme.primaryColor
      ..style = PaintingStyle.fill;
    for (var index = 0; index < values.length; index++) {
      if (values[index] <= 0) continue;
      final barHeight = chartHeight * values[index] / maximum;
      final leftX = left + index * step + (step - barWidth) / 2;
      final rect = Rect.fromLTWH(
        leftX,
        top + chartHeight - barHeight,
        barWidth,
        barHeight,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(4)),
        barPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RevenueTrendPainter oldDelegate) {
    if (oldDelegate.values.length != values.length) return true;
    for (var index = 0; index < values.length; index++) {
      if (oldDelegate.values[index] != values[index]) return true;
    }
    return false;
  }
}
