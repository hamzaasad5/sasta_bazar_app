import '../models/order_model.dart';

class OrderPeriod {
  final String label;
  final DateTime start;
  final DateTime end;

  const OrderPeriod({
    required this.label,
    required this.start,
    required this.end,
  });

  factory OrderPeriod.current(String label, {DateTime? now}) {
    final date = now ?? DateTime.now();
    final today = DateTime(date.year, date.month, date.day);
    late final DateTime start;
    late final DateTime end;

    switch (label) {
      case 'Today':
        start = today;
        end = today.add(const Duration(days: 1));
      case 'This Week':
        start = today.subtract(Duration(days: today.weekday - 1));
        end = start.add(const Duration(days: 7));
      case 'This Month':
        start = DateTime(date.year, date.month);
        end = DateTime(date.year, date.month + 1);
      case 'This Year':
        start = DateTime(date.year);
        end = DateTime(date.year + 1);
      default:
        throw ArgumentError.value(label, 'label', 'Unknown analytics period');
    }
    return OrderPeriod(label: label, start: start, end: end);
  }

  OrderPeriod previous() {
    late final DateTime previousStart;
    switch (label) {
      case 'Today':
        previousStart = start.subtract(const Duration(days: 1));
      case 'This Week':
        previousStart = start.subtract(const Duration(days: 7));
      case 'This Month':
        previousStart = DateTime(start.year, start.month - 1);
      case 'This Year':
        previousStart = DateTime(start.year - 1);
      default:
        throw ArgumentError.value(label, 'label', 'Unknown analytics period');
    }
    return OrderPeriod(label: label, start: previousStart, end: start);
  }

  bool includes(DateTime date) => !date.isBefore(start) && date.isBefore(end);
}

class OrderAnalytics {
  OrderAnalytics._();

  static bool isRevenueOrder(OrderModel order) {
    final status = order.status.trim().toLowerCase();
    return status == 'delivered' || status == 'completed';
  }

  static DateTime revenueDate(OrderModel order) =>
      order.deliveredAt ?? order.updatedAt ?? order.createdAt;

  static bool isRevenueOrderInPeriod(OrderModel order, OrderPeriod period) =>
      isRevenueOrder(order) && period.includes(revenueDate(order));

  static double productSales(OrderModel order) => order.items.fold<double>(
        0,
        (total, item) => total + item.price * item.quantity,
      );

  static List<OrderModel> inPeriod(
    Iterable<OrderModel> orders,
    OrderPeriod period,
  ) =>
      orders.where((order) => period.includes(order.createdAt)).toList();

  static double revenue(
    Iterable<OrderModel> orders, {
    OrderPeriod? period,
  }) =>
      orders
          .where((order) =>
              isRevenueOrder(order) &&
              (period == null || period.includes(revenueDate(order))))
          .fold<double>(0, (total, order) => total + productSales(order));

  static int deliveredItemCount(
    Iterable<OrderModel> orders, {
    OrderPeriod? period,
  }) =>
      orders
          .where((order) =>
              isRevenueOrder(order) &&
              (period == null || period.includes(revenueDate(order))))
          .fold<int>(
            0,
            (total, order) =>
                total +
                order.items.fold<int>(0, (sum, item) => sum + item.quantity),
          );

  static double? growthPercent(double current, double previous) {
    if (previous == 0) return current == 0 ? 0 : null;
    return ((current - previous) / previous.abs()) * 100;
  }
}
