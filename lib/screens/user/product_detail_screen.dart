import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/routes/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/providers/cart_provider.dart';
import '../../core/providers/product_provider.dart';
import '../../core/providers/wishlist_provider.dart';
import '../../core/providers/review_provider.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/models/product_model.dart';
import '../../core/models/review_model.dart';
import '../../core/widgets/product_image_widget.dart';
import '../../core/widgets/cart_icon_button.dart';
import '../../core/widgets/shop_widgets.dart';

class ProductDetailScreen extends StatefulWidget {
  final String productId;
  const ProductDetailScreen({super.key, required this.productId});
  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final _pageController = PageController();
  int _image = 0;
  int _quantity = 1;
  String? _size;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<WishlistProvider>().loadWishlist();
      context.read<ReviewProvider>().loadProductReviews(widget.productId);
      if (context.read<ProductProvider>().getProductById(widget.productId) ==
          null) context.read<ProductProvider>().ensureLoaded();
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductProvider>();
    final product = provider.getProductById(widget.productId);
    final available =
        product != null && product.isAvailable && product.stockQuantity > 0;
    return Scaffold(
      appBar: AppBar(
          title: const Text('A closer look'),
          centerTitle: false,
          leading: IconButton(
              tooltip: 'Back',
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () => context.canPop()
                  ? context.pop()
                  : context.go(AppRoutesConst.products)),
          actions: [
            Consumer<WishlistProvider>(
                builder: (context, wishlist, _) => IconButton(
                    tooltip: wishlist.isInWishlist(widget.productId)
                        ? 'Remove from wishlist'
                        : 'Save to wishlist',
                    icon: Icon(
                        wishlist.isInWishlist(widget.productId)
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: AppTheme.primaryColor),
                    onPressed: () =>
                        wishlist.toggleWishlist(widget.productId))),
            CartIconButton(onPressed: () => context.push(AppRoutesConst.cart)),
            const SizedBox(width: 8)
          ]),
      body: SafeArea(
          top: false,
          bottom: false,
          child: product == null
              ? provider.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ShopEmptyState(
                      icon: Icons.search_off_rounded,
                      title: 'This find is unavailable',
                      message: provider.error ?? 'Explore the collection for something else you’ll love.',
                      actionLabel: 'Back to shop',
                      onAction: () => context.go(AppRoutesConst.products))
              : Center(
                  child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: ListView(
                          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                          children: [
                            ClipRRect(
                                borderRadius: BorderRadius.circular(28),
                                child: AspectRatio(
                                    aspectRatio: 1.05,
                                    child: ColoredBox(
                                        color: AppTheme.surfaceColor,
                                        child: Stack(
                                            fit: StackFit.expand,
                                            children: [
                                              if (product.images.isEmpty)
                                                const Icon(Icons.image_outlined,
                                                    size: 64,
                                                    color:
                                                        AppTheme.primaryColor)
                                              else
                                                PageView.builder(
                                                    controller: _pageController,
                                                    itemCount:
                                                        product.images.length,
                                                    onPageChanged: (value) =>
                                                        setState(() =>
                                                            _image = value),
                                                    itemBuilder: (context,
                                                            index) =>
                                                        ProductImageWidget(
                                                            imageUrl: product
                                                                .images[index],
                                                            fit: BoxFit
                                                                .contain)),
                                              if (product.images.length > 1)
                                                Positioned(
                                                    bottom: 16,
                                                    left: 0,
                                                    right: 0,
                                                    child: Center(
                                                        child: Container(
                                                            padding: const EdgeInsets
                                                                .symmetric(
                                                                horizontal: 14,
                                                                vertical: 7),
                                                            decoration: BoxDecoration(
                                                                color: Colors
                                                                    .black87,
                                                                borderRadius:
                                                                    BorderRadius.circular(
                                                                        30)),
                                                            child: Text(
                                                                '${_image + 1} / ${product.images.length}',
                                                                style: const TextStyle(
                                                                    fontSize:
                                                                        11,
                                                                    color: AppTheme
                                                                        .secondaryColor))))),
                                            ])))),
                            const SizedBox(height: 24),
                            Text(product.category.toUpperCase(),
                                style: const TextStyle(
                                    color: AppTheme.primaryColor,
                                    fontSize: 11,
                                    letterSpacing: 2,
                                    fontWeight: FontWeight.w600)),
                            const SizedBox(height: 8),
                            Text(product.title,
                                style: const TextStyle(
                                    fontSize: 28,
                                    height: 1.25,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: -.7)),
                            const SizedBox(height: 12),
                            Text(shopPrice(product.price),
                                style: const TextStyle(
                                    color: AppTheme.primaryColor,
                                    fontSize: 27,
                                    fontWeight: FontWeight.w700)),
                            const SizedBox(height: 12),
                            Wrap(spacing: 16, runSpacing: 8, children: [
                              Row(mainAxisSize: MainAxisSize.min, children: [
                                const Icon(Icons.star_rounded,
                                    color: AppTheme.primaryColor, size: 18),
                                const SizedBox(width: 5),
                                Flexible(
                                    child: Text(
                                        '${product.rating.toStringAsFixed(1)}  (${product.reviewCount} reviews)',
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color:
                                                AppTheme.textSecondaryColor)))
                              ]),
                              Text(available ? 'In stock' : 'Out of stock',
                                  style: const TextStyle(
                                      color: AppTheme.secondaryColor,
                                      fontSize: 12)),
                            ]),
                            const SizedBox(height: 24),
                            const Divider(),
                            const SizedBox(height: 16),
                            if (product.availableSizes.isNotEmpty) ...[
                              const Text('Find your fit',
                                  style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w600)),
                              const SizedBox(height: 12),
                              Wrap(
                                  spacing: 10,
                                  runSpacing: 10,
                                  children: product.availableSizes
                                      .map((size) => ChoiceChip(
                                          label: Text(size),
                                          selected: (_size ??
                                                  product
                                                      .availableSizes.first) ==
                                              size,
                                          showCheckmark: false,
                                          onSelected: (_) =>
                                              setState(() => _size = size)))
                                      .toList()),
                              const SizedBox(height: 24),
                            ],
                            Row(children: [
                              const Expanded(
                                  child: Text('Quantity',
                                      style: TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w600))),
                              DecoratedBox(
                                  decoration: BoxDecoration(
                                      color: AppTheme.surfaceColor,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(color: shopBorder)),
                                  child: Row(children: [
                                    IconButton(
                                        tooltip: 'Decrease quantity',
                                        onPressed: _quantity > 1
                                            ? () => setState(() => _quantity--)
                                            : null,
                                        icon: const Icon(Icons.remove_rounded,
                                            size: 19)),
                                    Text('$_quantity'),
                                    IconButton(
                                        tooltip: 'Increase quantity',
                                        onPressed: _quantity <
                                                product.stockQuantity
                                            ? () => setState(() => _quantity++)
                                            : null,
                                        icon: const Icon(Icons.add_rounded,
                                            size: 19)),
                                  ])),
                            ]),
                            const SizedBox(height: 24),
                            ShopPanel(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                  const Text('The details',
                                      style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w600)),
                                  const SizedBox(height: 10),
                                  Text(product.description,
                                      style: const TextStyle(
                                          color: AppTheme.textSecondaryColor,
                                          fontSize: 13,
                                          height: 1.8))
                                ])),
                            ShopHeading(
                                title: 'From the community',
                                actionLabel: 'Write a review',
                                onAction: () => _review(context)),
                            Consumer<ReviewProvider>(
                                builder: (context, reviews, _) {
                              if (reviews.isLoading)
                                return const Padding(
                                    padding: EdgeInsets.all(24),
                                    child: Center(
                                        child: CircularProgressIndicator()));
                              if (reviews.error != null)
                                return const Text(
                                    'Reviews could not be loaded. Please try again later.',
                                    style: TextStyle(
                                        color: AppTheme.textSecondaryColor));
                              final items = reviews.productReviews
                                  .where((review) =>
                                      review.productId == widget.productId)
                                  .toList();
                              if (items.isEmpty)
                                return const Text(
                                    'Tried it? Be the first to share your thoughts.',
                                    style: TextStyle(
                                        color: AppTheme.textSecondaryColor,
                                        fontSize: 13));
                              return Column(
                                  children: items
                                      .map((review) => Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 12),
                                          child: ShopPanel(
                                              child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                Row(children: [
                                                  Expanded(
                                                      child: Text(
                                                          review.userName ??
                                                              'Customer',
                                                          style: const TextStyle(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600))),
                                                  const Icon(Icons.star_rounded,
                                                      size: 16,
                                                      color: AppTheme
                                                          .primaryColor),
                                                  Text(
                                                      ' ${review.rating.toStringAsFixed(1)}',
                                                      style: const TextStyle(
                                                          fontSize: 12))
                                                ]),
                                                const SizedBox(height: 10),
                                                Text(review.comment,
                                                    style: const TextStyle(
                                                        color: AppTheme
                                                            .textSecondaryColor,
                                                        height: 1.6)),
                                              ]))))
                                      .toList());
                            }),
                          ])))),
      bottomNavigationBar: product == null
          ? null
          : SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                decoration: const BoxDecoration(
                    color: AppTheme.surfaceColor,
                    border: Border(top: BorderSide(color: shopBorder))),
                child: Row(children: [
                  IconButton.outlined(
                      tooltip: 'Add to bag',
                      onPressed: available ? () => _add(product) : null,
                      style: IconButton.styleFrom(
                          padding: const EdgeInsets.all(16),
                          foregroundColor: AppTheme.primaryColor),
                      icon: const Icon(Icons.shopping_bag_outlined)),
                  const SizedBox(width: 12),
                  Expanded(
                      child: FilledButton(
                          onPressed: available
                              ? () {
                                  if (_add(product, showMessage: false))
                                    context.push(AppRoutesConst.checkout);
                                }
                              : null,
                          child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 5),
                              child: Text(
                                  available
                                      ? 'Buy now • ${shopPrice(product.price * _quantity)}'
                                      : 'Out of stock',
                                  textAlign: TextAlign.center)))),
                ]),
              )),
    );
  }

  bool _add(ProductModel product, {bool showMessage = true}) {
    if (!product.isAvailable || product.stockQuantity < _quantity) return false;
    context.read<CartProvider>().addToCart(
        product,
        _quantity,
        _size ??
            (product.availableSizes.isEmpty
                ? product.size
                : product.availableSizes.first));
    if (showMessage)
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('${product.title} added to your bag'),
          action: SnackBarAction(
              label: 'View bag',
              onPressed: () => context.push(AppRoutesConst.cart))));
    return true;
  }

  Future<void> _review(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    if (auth.currentUser == null) {
      context.push(AppRoutesConst.login);
      return;
    }
    final user = auth.currentUser!;
    final reviewProvider = context.read<ReviewProvider>();
    await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _ProductReviewDialog(
            onSubmit: (rating, comment) => reviewProvider.addReview(ReviewModel(
                  id: '',
                  productId: widget.productId,
                  userId: user.uid,
                  userName: user.displayName ?? 'Customer',
                  rating: rating,
                  comment: comment,
                  createdAt: DateTime.now(),
                ))));
  }
}

class _ProductReviewDialog extends StatefulWidget {
  final Future<bool> Function(double, String) onSubmit;
  const _ProductReviewDialog({required this.onSubmit});
  @override
  State<_ProductReviewDialog> createState() => _ProductReviewDialogState();
}

class _ProductReviewDialogState extends State<_ProductReviewDialog> {
  final _controller = TextEditingController();
  double _rating = 5;
  bool _busy = false;
  String? _error;
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
      canPop: !_busy,
      child: AlertDialog(
        scrollable: true,
        icon: const Icon(Icons.rate_review_outlined,
            color: AppTheme.primaryColor),
        title: const Text('How was your find?'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Your experience helps others choose.',
              style:
                  TextStyle(color: AppTheme.textSecondaryColor, fontSize: 12)),
          const SizedBox(height: 16),
          Wrap(
              alignment: WrapAlignment.center,
              children: List.generate(
                  5,
                  (index) => IconButton(
                      tooltip: '${index + 1} stars',
                      onPressed: _busy
                          ? null
                          : () => setState(() => _rating = index + 1.0),
                      icon: Icon(
                          index < _rating
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          color: AppTheme.primaryColor)))),
          const SizedBox(height: 16),
          TextField(
              controller: _controller,
              enabled: !_busy,
              maxLines: 4,
              maxLength: 1000,
              decoration: InputDecoration(
                  hintText: 'What did you like about it?',
                  errorText: _error,
                  errorMaxLines: 3)),
        ]),
        actions: [
          TextButton(
              onPressed: _busy ? null : () => Navigator.pop(context),
              child: const Text('Maybe later')),
          FilledButton(
              onPressed: _busy
                  ? null
                  : () async {
                      if (_controller.text.trim().isEmpty) {
                        setState(() => _error = 'Please share a few words.');
                        return;
                      }
                      setState(() {
                        _busy = true;
                        _error = null;
                      });
                      bool success;
                      try {
                        success = await widget.onSubmit(
                            _rating, _controller.text.trim());
                      } catch (_) {
                        success = false;
                      }
                      if (!mounted) return;
                      setState(() => _busy = false);
                      if (success) {
                        Navigator.pop(context);
                      } else {
                        setState(() => _error =
                            'Could not submit your review. Please try again.');
                      }
                    },
              child: Text(_busy ? 'Submitting…' : 'Share review')),
        ],
      ));
}
