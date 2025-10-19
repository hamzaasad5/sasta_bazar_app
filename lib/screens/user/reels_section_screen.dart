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
      context.read<ReelProvider>().loadReels();
      context.read<CategoryProvider>().loadCategories();
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        toolbarHeight: 60,
        title: const AppBarLogoWidget(),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.push('/'),
        ),
        actions: [
          CartIconButton(onPressed: () => context.push(AppRoutesConst.cart)),
        ],
      ),
      body: Consumer<ReelProvider>(
        builder: (context, reelProvider, child) {
          if (reelProvider.isLoading) {
            return const Center(
              child: CircularProgressIndicator(
                color: AppTheme.primaryColor,
              ),
            );
          }

          // Filter reels by category
          final filteredReels = _selectedCategory == 'All'
              ? reelProvider.reels
              : reelProvider.reels
                  .where((reel) => reel.category == _selectedCategory)
                  .toList();

          if (filteredReels.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.videocam_off,
                    size: 64,
                    color: Colors.grey[600],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _selectedCategory == 'All'
                        ? 'No reels available'
                        : 'No reels in $_selectedCategory category',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
            );
          }

          return Stack(
            children: [
              // Full-screen video PageView
              PageView.builder(
                controller: _pageController,
                scrollDirection: Axis.vertical,
                onPageChanged: (index) {
                  setState(() {
                    _currentIndex = index;
                  });
                },
                itemCount: filteredReels.length,
                itemBuilder: (context, index) {
                  final reel = filteredReels[index];
                  return _buildFullScreenReel(reel, index);
                },
              ),
              
              // Category filter overlay at top
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Container(
                  height: 50,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Consumer<CategoryProvider>(
                    builder: (context, categoryProvider, child) {
                      final categories = ['All', ...categoryProvider.categories];
                      
                      // If no categories from admin, show only "All"
                      if (categoryProvider.categories.isEmpty) {
                        return Center(
                          child: FilterChip(
                            label: const Text(
                              'All',
                              style: TextStyle(
                                color: Colors.black,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            selected: _selectedCategory == 'All',
                            onSelected: (selected) {
                              setState(() {
                                _selectedCategory = 'All';
                                _currentIndex = 0;
                              });
                              context.read<ReelProvider>().setSelectedCategory('All');
                              _pageController.animateToPage(
                                0,
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeInOut,
                              );
                            },
                            backgroundColor: Colors.black.withOpacity(0.7),
                            selectedColor: AppTheme.primaryColor,
                            checkmarkColor: Colors.black,
                          ),
                        );
                      }
                      
                      return ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: categories.length,
                        itemBuilder: (context, index) {
                          final category = categories[index];
                      final isSelected = category == _selectedCategory;
                      
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(
                            category,
                            style: TextStyle(
                              color: isSelected ? Colors.black : Colors.white,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                          selected: isSelected,
                          onSelected: (selected) {
                            setState(() {
                              _selectedCategory = category;
                              _currentIndex = 0;
                            });
                            context.read<ReelProvider>().setSelectedCategory(category);
                            _pageController.animateToPage(
                              0,
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeInOut,
                            );
                          },
                          backgroundColor: Colors.black.withOpacity(0.7),
                          selectedColor: AppTheme.primaryColor,
                          checkmarkColor: Colors.black,
                        ),
                      );
                    },
                      );
                    },
                  ),
                ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 2),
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
                            children: (reel.availableSizes as List<String>).map<Widget>((size) {
                              return Container(
                                margin: const EdgeInsets.only(right: 8),
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
