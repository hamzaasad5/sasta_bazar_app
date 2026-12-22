import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/product_model.dart';
import '../theme/app_theme.dart';
import 'product_image_widget.dart';

String shopPrice(num value) => 'Rs ${NumberFormat('#,##0.##').format(value)}';

const shopBorder = Color(0xFF303038);

class ShopPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const ShopPanel(
      {super.key,
      required this.child,
      this.padding = const EdgeInsets.all(20)});
  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
            color: AppTheme.surfaceColor,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: shopBorder)),
        child: child,
      );
}

class ShopHeading extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  const ShopHeading(
      {super.key,
      required this.title,
      this.subtitle,
      this.actionLabel,
      this.onAction});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 28, 12, 16),
        child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.5)),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(subtitle!,
                      style: const TextStyle(
                          color: AppTheme.textSecondaryColor, fontSize: 12))
                ],
              ])),
          if (onAction != null)
            Flexible(
                child: TextButton(
                    onPressed: onAction,
                    child: Text(actionLabel ?? 'View all'))),
        ]),
      );
}

class ShopEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  const ShopEmptyState(
      {super.key,
      required this.icon,
      required this.title,
      required this.message,
      this.actionLabel,
      this.onAction});
  @override
  Widget build(BuildContext context) => Center(
          child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: .08),
                  shape: BoxShape.circle),
              child: Icon(icon, size: 36, color: AppTheme.primaryColor)),
          const SizedBox(height: 24),
          Text(title,
              textAlign: TextAlign.center,
              style:
                  const TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text(message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: AppTheme.textSecondaryColor, height: 1.6)),
          if (onAction != null) ...[
            const SizedBox(height: 24),
            FilledButton(
                onPressed: onAction, child: Text(actionLabel ?? 'Try again'))
          ],
        ]),
      ));
}

class ShopProductCard extends StatelessWidget {
  final ProductModel product;
  final VoidCallback onOpen;
  final VoidCallback? onAdd;
  const ShopProductCard(
      {super.key, required this.product, required this.onOpen, this.onAdd});
  @override
  Widget build(BuildContext context) => Material(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
            onTap: onOpen,
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                  child: Stack(fit: StackFit.expand, children: [
                if (product.images.isNotEmpty)
                  ProductImageWidget(
                      imageUrl: product.images.first,
                      width: shopGridItemWidth(context),
                      height: 260,
                      fit: BoxFit.cover)
                else
                  const ColoredBox(
                      color: AppTheme.cardColor,
                      child: Icon(Icons.image_outlined,
                          color: AppTheme.primaryColor, size: 36)),
                Positioned(
                    left: 10,
                    top: 10,
                    right: 10,
                    child: Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: .8),
                                borderRadius: BorderRadius.circular(30)),
                            child: Text(product.category,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 10,
                                    color: AppTheme.secondaryColor))))),
              ])),
              Padding(
                  padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(product.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                height: 1.4)),
                        const SizedBox(height: 10),
                        Row(children: [
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                Text(shopPrice(product.price),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        color: AppTheme.primaryColor,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15)),
                                const SizedBox(height: 4),
                                Text(
                                    product.stockQuantity > 0 &&
                                            product.isAvailable
                                        ? 'Available now'
                                        : 'Out of stock',
                                    style: const TextStyle(
                                        fontSize: 10,
                                        color: AppTheme.textSecondaryColor)),
                              ])),
                          IconButton.filledTonal(
                              tooltip: 'Choose ${product.title}',
                              onPressed: product.stockQuantity > 0 &&
                                      product.isAvailable
                                  ? (onAdd ?? onOpen)
                                  : null,
                              style: IconButton.styleFrom(
                                  backgroundColor: AppTheme.primaryColor,
                                  foregroundColor: Colors.black),
                              icon: const Icon(Icons.add_rounded, size: 22)),
                        ]),
                      ])),
            ])),
      );
}

double shopGridItemWidth(BuildContext context) {
  final viewportWidth = math.min(MediaQuery.of(context).size.width, 1200.0);
  final crossAxisExtent = math.max(1.0, viewportWidth - 40);
  final columns = crossAxisExtent < 320
      ? 1
      : crossAxisExtent < 700
          ? 2
          : crossAxisExtent < 1000
              ? 3
              : 4;
  return (crossAxisExtent - 14 * (columns - 1)) / columns;
}

SliverGridDelegate shopGridDelegate(BuildContext context, double width) {
  final columns = width < 320
      ? 1
      : width < 700
          ? 2
          : width < 1000
              ? 3
              : 4;
  final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
  return SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: columns,
    crossAxisSpacing: 14,
    mainAxisSpacing: 18,
    mainAxisExtent:
        (width < 320 ? 380 : 310) + (textScale - 1).clamp(0, 3) * 115,
  );
}

class ShopTotalRow extends StatelessWidget {
  final String label;
  final num amount;
  final bool emphasized;
  const ShopTotalRow(
      {super.key,
      required this.label,
      required this.amount,
      this.emphasized = false});
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Expanded(
            child: Text(label,
                style: TextStyle(
                    color:
                        emphasized ? Colors.white : AppTheme.textSecondaryColor,
                    fontSize: emphasized ? 18 : 13))),
        Flexible(
            child: Text(shopPrice(amount),
                textAlign: TextAlign.end,
                style: TextStyle(
                    color: emphasized ? AppTheme.primaryColor : Colors.white,
                    fontWeight: emphasized ? FontWeight.w700 : FontWeight.w500,
                    fontSize: emphasized ? 22 : 14))),
      ]));
}

class ShopSteps extends StatelessWidget {
  final int current;
  const ShopSteps({super.key, required this.current});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (var i = 0; i < 3; i++)
            Expanded(
                child: Column(children: [
              CircleAvatar(
                  radius: 15,
                  backgroundColor:
                      i <= current ? AppTheme.primaryColor : AppTheme.cardColor,
                  child: i < current
                      ? const Icon(Icons.check_rounded,
                          color: Colors.black, size: 16)
                      : Text('${i + 1}',
                          textScaler: TextScaler.noScaling,
                          style: TextStyle(
                              fontSize: 12,
                              color: i <= current
                                  ? Colors.black
                                  : AppTheme.textSecondaryColor))),
              const SizedBox(height: 6),
              Text(['Bag', 'Details', 'Order'][i],
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 11,
                      color: i <= current
                          ? AppTheme.secondaryColor
                          : AppTheme.textSecondaryColor)),
            ])),
        ]),
      );
}
