import '../../core/widgets/shop_widgets.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers/reel_provider.dart';
import '../../core/providers/cart_provider.dart';
import '../../core/providers/category_provider.dart';
import '../../core/routes/app_router.dart';
import '../../core/widgets/app_bottom_nav.dart';
import '../../core/models/product_model.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/reel_video_widget.dart';
import '../../core/widgets/app_bar_logo_widget.dart';
import '../../core/widgets/cart_icon_button.dart';

class ReelsSectionScreen extends StatefulWidget {
  const ReelsSectionScreen({super.key});

  @override
  State<ReelsSectionScreen> createState() => _ReelsSectionScreenState();
}

class _ReelsSectionScreenState extends State<ReelsSectionScreen> {
  String _selectedCategory = 'All';
  PageController _pageController = PageController();
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ReelProvider>().ensureLoaded();
      context.read<CategoryProvider>().ensureLoaded();
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _selectCategory(String category) {
    setState(() {
      _selectedCategory = category;
      _currentIndex = 0;
    });
    context.read<ReelProvider>().setSelectedCategory(category);
    if (_pageController.hasClients) {
      _pageController.jumpToPage(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      // The first Android/system Back while a category is selected returns
      // the reel feed to All instead of popping the tab and closing the app.
      canPop: _selectedCategory == 'All',
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _selectedCategory != 'All') {
          _selectCategory('All');
        }
      },
      child: Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        toolbarHeight: 60,
        title: const AppBarLogoWidget(),
        automaticallyImplyLeading: false,
        actions: [
          CartIconButton(onPressed: () => context.push(AppRoutesConst.cart)),
        ],
      ),
      body: Consumer<ReelProvider>(
        builder: (context, reelProvider, child) {
          final filteredReels = _selectedCategory == 'All'
              ? reelProvider.reels
              : reelProvider.reels
                  .where((reel) => reel.category == _selectedCategory)
                  .toList();

          Widget content;
          if (reelProvider.isLoading) {
            content = const Center(
                child: CircularProgressIndicator(color: AppTheme.primaryColor));
          } else if (reelProvider.error != null) {
            content = ShopEmptyState(
                icon: Icons.wifi_off_rounded,
                title: 'Videos could not load',
                message: reelProvider.error!,
                onAction: () => reelProvider.loadReels());
          } else if (filteredReels.isEmpty) {
            content = Center(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 64, 24, 24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.videocam_off_rounded,
                      size: 58, color: Colors.grey[600]),
                  const SizedBox(height: 14),
                  Text(
                    _selectedCategory == 'All'
                        ? 'No reels available yet'
                        : 'No reels in $_selectedCategory yet',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: Colors.grey[300],
                        fontSize: 17,
                        fontWeight: FontWeight.w600),
                  ),
                  if (_selectedCategory != 'All') ...[
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () => _selectCategory('All'),
                      icon: const Icon(Icons.grid_view_rounded),
                      label: const Text('Show all reels'),
                    ),
                  ],
                ]),
              ),
            );
          } else {
            content = PageView.builder(
              key: ValueKey(_selectedCategory),
              controller: _pageController,
              scrollDirection: Axis.vertical,
              onPageChanged: (index) => setState(() => _currentIndex = index),
              itemCount: filteredReels.length,
              itemBuilder: (context, index) =>
                  _buildFullScreenReel(filteredReels[index], index),
            );
          }

          return Stack(children: [
            Positioned.fill(child: content),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SizedBox(
                height: 54,
                child: Consumer<CategoryProvider>(
                  builder: (context, categoryProvider, _) {
                    final categories = <String>[
                      'All',
                      ...categoryProvider.categoriesFor(
                        reelProvider.reels.map((reel) => reel.category),
                      ),
                    ];
                    return ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      scrollDirection: Axis.horizontal,
                      itemCount: categories.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final category = categories[index];
                        final selected = category == _selectedCategory;
                        return FilterChip(
                          label: Text(category),
                          selected: selected,
                          showCheckmark: false,
                          onSelected: (_) => _selectCategory(category),
                          backgroundColor: Colors.black.withOpacity(.72),
                          selectedColor: AppTheme.primaryColor,
                          labelStyle: TextStyle(
                              color: selected ? Colors.black : Colors.white,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w500),
                          side: BorderSide(
                              color: selected
                                  ? AppTheme.primaryColor
                                  : Colors.white24),
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ]);
        },
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 2),
      ),
    );
  }

  Widget _buildFullScreenReel(dynamic reel, int index) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      color: Colors.black,
      child: Stack(
        children: [
          // Full-screen video
          Positioned.fill(
            child: ReelVideoWidget(
              videoUrl: reel.videoUrl ?? '',
              thumbnailUrl: reel.thumbnailUrl,
              width: double.infinity,
              height: double.infinity,
              fit: BoxFit.cover,
              autoPlay: index == _currentIndex, // Auto-play current video
              showControls: false, // Hide default controls
            ),
          ),

          // Gradient overlay for better text readability (does not block taps)
          Positioned.fill(
            child: IgnorePointer(
              ignoring: true,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withOpacity(0.3),
                      Colors.transparent,
                      Colors.transparent,
                      Colors.black.withOpacity(0.7),
                    ],
                    stops: const [0.0, 0.3, 0.7, 1.0],
                  ),
                ),
              ),
            ),
          ),

          // Product info overlay at bottom
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Product title
                  Text(
                    reel.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),

                  // Price and sizes
                  Row(
                    children: [
                      Text(
                        '₨${reel.price.toStringAsFixed(2)}',
                        style: TextStyle(
                          color: AppTheme.primaryColor,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: (reel.availableSizes as List<String>)
                                .map<Widget>((size) {
                              return Container(
                                margin: const EdgeInsets.only(right: 8),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  'Size: $size',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Add to Cart button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        // Create a ProductModel object from reel for cart
                        final productModel = ProductModel(
                          id: reel.id,
                          title: reel.title,
                          description: reel.description,
                          price: reel.price,
                          images: [reel.thumbnailUrl ?? ''],
                          category: reel.category,
                          size: reel.size,
                          availableSizes: reel.availableSizes,
                          isAvailable: reel.isAvailable,
                          stockQuantity: reel.stockQuantity,
                          rating: reel.rating,
                          reviewCount: reel.reviewCount,
                          createdAt: reel.createdAt,
                          updatedAt: reel.updatedAt,
                        );

                        context.read<CartProvider>().addToCart(productModel);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('${reel.title} added to cart'),
                            backgroundColor: AppTheme.primaryColor,
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        'Add to Cart',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Video index indicator (optional)
          Positioned(
            top: 60,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${index + 1} / ${context.read<ReelProvider>().reels.length}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
