import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/routes/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/providers/cart_provider.dart';
import '../../core/models/order_model.dart';
import '../../core/widgets/product_image_widget.dart';
import '../../core/widgets/app_bottom_nav.dart';
import '../../core/widgets/shop_widgets.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    return Scaffold(
      appBar: AppBar(
          title: const Text('Your shopping bag'),
          centerTitle: false,
          automaticallyImplyLeading: false,
          actions: [
            if (cart.itemCount > 0)
              IconButton(
                  tooltip: 'Clear bag',
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () => _clear(context, cart)),
            const SizedBox(width: 8)
          ]),
      body: SafeArea(
          top: false,
          bottom: false,
          child: cart.itemCount == 0
              ? ShopEmptyState(
                  icon: Icons.shopping_bag_outlined,
                  title: 'Your bag is waiting',
                  message:
                      'Found something you love?\nKeep your favourites together here.',
                  actionLabel: 'Explore the collection',
                  onAction: () => context.go(AppRoutesConst.products))
              : Center(
                  child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                        children: [
                          const ShopSteps(current: 0),
                          const SizedBox(height: 28),
                          Row(children: [
                            const Expanded(
                                child: Text('A few good finds',
                                    style: TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: -.7))),
                            Text(
                                '${cart.cartItems.fold<int>(0, (sum, item) => sum + item.quantity)} items',
                                style: const TextStyle(
                                    color: AppTheme.textSecondaryColor,
                                    fontSize: 12))
                          ]),
                          const SizedBox(height: 20),
                          ...cart.cartItems.map((item) => Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: _item(context, cart, item))),
                          const SizedBox(height: 12),
                          ShopPanel(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                const Text('Order summary',
                                    style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w600)),
                                const SizedBox(height: 14),
                                ShopTotalRow(
                                    label: 'Subtotal', amount: cart.subtotal),
                                ShopTotalRow(
                                    label: 'Delivery',
                                    amount: cart.shippingCost),
                                ShopTotalRow(label: 'Tax', amount: cart.tax),
                                const Divider(height: 28),
                                ShopTotalRow(
                                    label: 'Total',
                                    amount: cart.total,
                                    emphasized: true),
                              ])),
                          const SizedBox(height: 16),
                          const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.receipt_long_outlined,
                                    size: 16, color: AppTheme.primaryColor),
                                SizedBox(width: 8),
                                Flexible(
                                    child: Text(
                                        'Review your details in the next step',
                                        style: TextStyle(
                                            fontSize: 11,
                                            color:
                                                AppTheme.textSecondaryColor)))
                              ]),
                          const SizedBox(height: 24),
                          FilledButton(
                              onPressed: () =>
                                  context.push(AppRoutesConst.checkout),
                              child: const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 4),
                                  child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Flexible(
                                            child:
                                                Text('Continue to checkout')),
                                        SizedBox(width: 12),
                                        Icon(Icons.arrow_forward_rounded,
                                            size: 20)
                                      ]))),
                          TextButton(
                              onPressed: () =>
                                  context.go(AppRoutesConst.products),
                              child: const Text('Keep exploring')),
                        ],
                      )))),
      bottomNavigationBar: const AppBottomNav(currentIndex: 3),
    );
  }

  Widget _item(BuildContext context, CartProvider cart, OrderItem item) =>
      ShopPanel(
          padding: const EdgeInsets.all(14),
          child: Column(children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              InkWell(
                  onTap: () => context
                      .push('/product/${Uri.encodeComponent(item.productId)}'),
                  child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: SizedBox(
                          width: 76,
                          height: 90,
                          child: item.productImage.isEmpty
                              ? const ColoredBox(
                                  color: AppTheme.cardColor,
                                  child: Icon(Icons.image_outlined,
                                      color: AppTheme.primaryColor))
                              : ProductImageWidget(
                                  imageUrl: item.productImage,
                                  fit: BoxFit.cover)))),
              const SizedBox(width: 14),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(item.productTitle,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Text(shopPrice(item.price),
                        style: const TextStyle(
                            color: AppTheme.primaryColor,
                            fontWeight: FontWeight.w600)),
                    if (item.size.isNotEmpty)
                      TextButton(
                          onPressed: item.availableSizes.isEmpty
                              ? null
                              : () => _sizes(context, cart, item),
                          style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              alignment: Alignment.centerLeft),
                          child: Text('Size: ${item.size}',
                              style: const TextStyle(
                                  color: AppTheme.textSecondaryColor,
                                  fontSize: 12))),
                  ])),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              DecoratedBox(
                  decoration: BoxDecoration(
                      color: AppTheme.backgroundColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: shopBorder)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(
                        tooltip: 'Decrease quantity',
                        onPressed: () => cart.updateQuantity(
                            item.productId, item.quantity - 1,
                            size: item.size),
                        icon: const Icon(Icons.remove_rounded, size: 18)),
                    Text('${item.quantity}',
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600)),
                    IconButton(
                        tooltip: 'Increase quantity',
                        onPressed: () => cart.updateQuantity(
                            item.productId, item.quantity + 1,
                            size: item.size),
                        icon: const Icon(Icons.add_rounded, size: 18)),
                  ])),
              const Spacer(),
              IconButton(
                  tooltip: 'Remove ${item.productTitle}',
                  onPressed: () =>
                      cart.removeFromCart(item.productId, size: item.size),
                  icon: const Icon(Icons.delete_outline_rounded,
                      size: 21, color: AppTheme.textSecondaryColor)),
            ]),
          ]));

  Future<void> _sizes(
          BuildContext context, CartProvider cart, OrderItem item) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (sheetContext) => ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(sheetContext).height * .7),
            child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Find your fit',
                          style: TextStyle(
                              fontSize: 24, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      Text(item.productTitle,
                          style: const TextStyle(
                              color: AppTheme.textSecondaryColor)),
                      const SizedBox(height: 16),
                      ...item.availableSizes.map((size) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(size),
                          trailing: Icon(
                              item.size == size
                                  ? Icons.check_circle_rounded
                                  : Icons.circle_outlined,
                              color: item.size == size
                                  ? AppTheme.primaryColor
                                  : shopBorder),
                          onTap: () {
                            cart.updateSize(item.productId, size,
                                size: item.size);
                            Navigator.pop(sheetContext);
                          })),
                    ]))),
      );

  Future<void> _clear(BuildContext context, CartProvider cart) async {
    final clear = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
              scrollable: true,
              icon: const Icon(Icons.shopping_bag_outlined,
                  color: AppTheme.primaryColor, size: 32),
              title: const Text('Start a fresh bag?'),
              content: const Text(
                  'This will remove all the items in your bag. You can add them again from the shop.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(dialogContext, false),
                    child: const Text('Keep my items')),
                FilledButton(
                    onPressed: () => Navigator.pop(dialogContext, true),
                    child: const Text('Clear bag'))
              ],
            ));
    if (clear == true) cart.clearCart();
  }
}
