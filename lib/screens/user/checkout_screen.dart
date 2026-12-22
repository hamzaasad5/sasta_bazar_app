import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/routes/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/providers/cart_provider.dart';
import '../../core/providers/order_provider.dart';
import '../../core/models/order_model.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/widgets/custom_widgets.dart';
import '../../core/widgets/shop_widgets.dart';
import '../../core/providers/address_provider.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({Key? key}) : super(key: key);

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _cityController = TextEditingController();

  String _selectedPaymentMethod = 'cod';
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final authProvider = context.read<AuthProvider>();
    if (authProvider.currentUser != null) {
      _emailController.text = authProvider.currentUser!.email ?? '';
      // Load and prefill default address
      context
          .read<AddressProvider>()
          .loadUserAddresses(authProvider.currentUser!.uid)
          .then((_) {
        if (!mounted) return;
        final def = context.read<AddressProvider>().defaultAddress;
        if (def != null) {
          _nameController.text = def.name;
          _phoneController.text = def.phone;
          _addressController.text = def.address;
          _cityController.text = def.city;
        }
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    return PopScope(
        canPop: !_isLoading,
        child: Scaffold(
          appBar: AppBar(
              title: const Text('Make it yours'),
              centerTitle: false,
              leading: IconButton(
                  tooltip: 'Back to bag',
                  icon: const Icon(Icons.arrow_back_rounded),
                  onPressed: _isLoading
                      ? null
                      : () => context.canPop()
                          ? context.pop()
                          : context.go(AppRoutesConst.cart))),
          body: SafeArea(
              top: false,
              child: cart.cartItems.isEmpty
                  ? ShopEmptyState(
                      icon: Icons.shopping_bag_outlined,
                      title: 'Your bag is empty',
                      message: 'Choose something you love before checking out.',
                      actionLabel: 'Explore the shop',
                      onAction: () => context.go(AppRoutesConst.products))
                  : Center(
                      child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 760),
                          child: Form(
                              key: _formKey,
                              child: ListView(
                                keyboardDismissBehavior:
                                    ScrollViewKeyboardDismissBehavior.onDrag,
                                padding:
                                    const EdgeInsets.fromLTRB(20, 12, 20, 32),
                                children: [
                                  const ShopSteps(current: 1),
                                  const SizedBox(height: 28),
                                  const Text('The final little details.',
                                      style: TextStyle(
                                          fontSize: 27,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: -.8)),
                                  const SizedBox(height: 8),
                                  const Text(
                                      'Tell us where to send your finds.',
                                      style: TextStyle(
                                          color: AppTheme.textSecondaryColor,
                                          fontSize: 13)),
                                  const SizedBox(height: 24),
                                  ShopPanel(
                                      child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                        _sectionTitle(
                                            Icons.local_shipping_outlined,
                                            'Delivery details'),
                                        const SizedBox(height: 20),
                                        CustomTextField(
                                            controller: _nameController,
                                            labelText: 'Full name',
                                            prefixIcon: Icons.person_outline,
                                            validator: (value) =>
                                                _required(value, 'your name')),
                                        const SizedBox(height: 16),
                                        CustomTextField(
                                            controller: _emailController,
                                            labelText: 'Email address',
                                            prefixIcon: Icons.mail_outline,
                                            keyboardType:
                                                TextInputType.emailAddress,
                                            validator: (value) {
                                              if (value == null ||
                                                  !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                                                      .hasMatch(value.trim()))
                                                return 'Enter a valid email address';
                                              return null;
                                            }),
                                        const SizedBox(height: 16),
                                        CustomTextField(
                                            controller: _phoneController,
                                            labelText: 'Phone number',
                                            prefixIcon: Icons.phone_outlined,
                                            keyboardType: TextInputType.phone,
                                            validator: (value) {
                                              final digits = (value ?? '')
                                                  .replaceAll(
                                                      RegExp(r'\D'), '');
                                              return digits.length < 10 ||
                                                      digits.length > 15
                                                  ? 'Enter a valid phone number'
                                                  : null;
                                            }),
                                        const SizedBox(height: 16),
                                        CustomTextField(
                                            controller: _addressController,
                                            labelText: 'Street address',
                                            prefixIcon:
                                                Icons.location_on_outlined,
                                            maxLines: 3,
                                            validator: (value) => _required(
                                                value,
                                                'your delivery address')),
                                        const SizedBox(height: 16),
                                        CustomTextField(
                                            controller: _cityController,
                                            labelText: 'City',
                                            prefixIcon:
                                                Icons.location_city_outlined,
                                            validator: (value) =>
                                                _required(value, 'your city')),
                                      ])),
                                  const SizedBox(height: 20),
                                  ShopPanel(
                                      child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                        _sectionTitle(
                                            Icons
                                                .account_balance_wallet_outlined,
                                            'Payment method'),
                                        const SizedBox(height: 8),
                                        const Text('Choose what works for you.',
                                            style: TextStyle(
                                                color:
                                                    AppTheme.textSecondaryColor,
                                                fontSize: 12)),
                                        const SizedBox(height: 18),
                                        _payment(
                                            'cod',
                                            Icons.payments_outlined,
                                            'Cash on delivery',
                                            'Pay when your order arrives'),
                                        const SizedBox(height: 12),
                                        _payment(
                                            'advance',
                                            Icons.account_balance_outlined,
                                            'Bank transfer',
                                            'Transfer your payment in advance'),
                                        if (_selectedPaymentMethod ==
                                            'advance') ...[
                                          const SizedBox(height: 20),
                                          const Divider(),
                                          const SizedBox(height: 12),
                                          const Text('Transfer details',
                                              style: TextStyle(
                                                  color: AppTheme.primaryColor,
                                                  fontWeight: FontWeight.w600)),
                                          const SizedBox(height: 14),
                                          _bank('Bank', 'Meezan bank'),
                                          _bank('Account title', 'Adnan baig'),
                                          _bank('IBAN',
                                              'PK71MEZN0002250104778958'),
                                          _bank('Branch code', '0225'),
                                          _bank('Branch',
                                              'Q Block DHA Phase 2 Branch LHR'),
                                          const SizedBox(height: 12),
                                          Text(
                                              'Transfer ${shopPrice(cart.total)}. After placing your order, include its number with your payment proof and send it via WhatsApp: 03223500500.',
                                              style: const TextStyle(
                                                  color: AppTheme
                                                      .textSecondaryColor,
                                                  fontSize: 12,
                                                  height: 1.7)),
                                        ],
                                      ])),
                                  const SizedBox(height: 20),
                                  ShopPanel(
                                      child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                        _sectionTitle(
                                            Icons.receipt_long_outlined,
                                            'Your order'),
                                        const SizedBox(height: 16),
                                        ...cart.cartItems.map((item) => Padding(
                                            padding: const EdgeInsets.only(
                                                bottom: 12),
                                            child: Row(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Expanded(
                                                      child: Text(
                                                          '${item.productTitle} × ${item.quantity}',
                                                          style: const TextStyle(
                                                              fontSize: 12,
                                                              color: AppTheme
                                                                  .textSecondaryColor))),
                                                  const SizedBox(width: 12),
                                                  Flexible(
                                                      child: Text(
                                                          shopPrice(item.price *
                                                              item.quantity),
                                                          textAlign:
                                                              TextAlign.end,
                                                          style:
                                                              const TextStyle(
                                                                  fontSize:
                                                                      12))),
                                                ]))),
                                        const Divider(height: 24),
                                        ShopTotalRow(
                                            label: 'Subtotal',
                                            amount: cart.subtotal),
                                        ShopTotalRow(
                                            label: 'Delivery',
                                            amount: cart.shippingCost),
                                        ShopTotalRow(
                                            label: 'Tax', amount: cart.tax),
                                        const Divider(height: 28),
                                        ShopTotalRow(
                                            label: 'Total',
                                            amount: cart.total,
                                            emphasized: true),
                                      ])),
                                  const SizedBox(height: 24),
                                  FilledButton(
                                      onPressed:
                                          _isLoading ? null : _placeOrder,
                                      child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                              vertical: 5),
                                          child: _isLoading
                                              ? const SizedBox(
                                                  width: 22,
                                                  height: 22,
                                                  child:
                                                      CircularProgressIndicator(
                                                          strokeWidth: 2))
                                              : const Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: [
                                                      Icon(
                                                          Icons
                                                              .check_circle_outline_rounded,
                                                          size: 20),
                                                      SizedBox(width: 10),
                                                      Flexible(
                                                          child: Text(
                                                              'Place my order'))
                                                    ]))),
                                  const SizedBox(height: 12),
                                  const Text(
                                      'Please check your delivery and payment details before placing the order.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                          fontSize: 11,
                                          color: AppTheme.textSecondaryColor,
                                          height: 1.6)),
                                ],
                              ))))),
        ));
  }

  String? _required(String? value, String label) =>
      value == null || value.trim().isEmpty ? 'Please enter $label' : null;
  Widget _sectionTitle(IconData icon, String title) => Row(children: [
        Icon(icon, color: AppTheme.primaryColor, size: 22),
        const SizedBox(width: 10),
        Expanded(
            child: Text(title,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)))
      ]);
  Widget _bank(String label, String value) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            style: const TextStyle(
                color: AppTheme.textSecondaryColor, fontSize: 11)),
        const SizedBox(height: 4),
        SelectableText(value, style: const TextStyle(fontSize: 13))
      ]));
  Widget _payment(String value, IconData icon, String title, String subtitle) {
    final selected = _selectedPaymentMethod == value;
    return AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
            color: selected
                ? AppTheme.primaryColor.withValues(alpha: .07)
                : AppTheme.backgroundColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
                color: selected ? AppTheme.primaryColor : shopBorder)),
        child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
            enabled: !_isLoading,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            leading: Icon(icon, color: AppTheme.primaryColor),
            title: Text(title,
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            subtitle: Text(subtitle,
                style: const TextStyle(
                    fontSize: 11, color: AppTheme.textSecondaryColor)),
            trailing: Icon(
                selected ? Icons.check_circle_rounded : Icons.circle_outlined,
                size: 20,
                color: selected ? AppTheme.primaryColor : shopBorder),
            onTap: () => setState(() => _selectedPaymentMethod = value))));
  }

  Future<void> _placeOrder() async {
    if (_isLoading || !(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final cartProvider = context.read<CartProvider>();
      final orderProvider = context.read<OrderProvider>();
      final authProvider = context.read<AuthProvider>();

      if (authProvider.currentUser == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please login to place an order'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      // Create order
      final order = OrderModel(
        id: '', // Firestore will generate the ID automatically
        userId: authProvider.currentUser!.uid,
        userName: _nameController.text.trim(),
        items: cartProvider.cartItems,
        totalAmount: cartProvider.total,
        status: 'pending',
        paymentMethod: _selectedPaymentMethod,
        shippingAddress:
            '${_addressController.text.trim()}, ${_cityController.text.trim()}',
        phoneNumber: _phoneController.text.trim(),
        createdAt: DateTime.now(),
      );

      final success = await orderProvider.createOrder(order);
      if (!success) {
        throw StateError('Order could not be saved. Please try again.');
      }

      // Clear cart
      cartProvider.clearCart();
      if (!mounted) return;

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Order placed successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      // Navigate to orders screen
      context.go(AppRoutesConst.orders);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error placing order: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted)
        setState(() {
          _isLoading = false;
        });
    }
  }
}
