import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers/product_provider.dart';
import '../../core/providers/cart_provider.dart';
import '../../core/providers/category_provider.dart';
import '../../core/routes/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/product_image_widget.dart';
import '../../core/widgets/app_bar_logo_widget.dart';
import '../../core/widgets/cart_icon_button.dart';
import '../../core/widgets/app_bottom_nav.dart';


class ProductsScreen extends StatefulWidget {
  final String? initialCategory;
  const ProductsScreen({super.key, this.initialCategory});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  String _selectedCategory = 'All';
  String? _initialCategoryParam;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProductProvider>().loadProducts();
      context.read<CategoryProvider>().loadCategories();

      final fromQuery = widget.initialCategory;
      if (fromQuery != null && fromQuery.isNotEmpty) {
        _initialCategoryParam = fromQuery;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppTheme.backgroundColor,
        foregroundColor: Colors.white,
        elevation: 0,
        toolbarHeight: 90,
        title: const AppBarLogoWidget(),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
          onPressed: () => context.push('/'),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: Colors.white),
            onPressed: () => context.push(AppRoutesConst.search),
          ),
          CartIconButton(onPressed: () => context.push(AppRoutesConst.cart)),
        ],
      ),
      body: Column(
        children: [
          // Category Selector
          Consumer<CategoryProvider>(
            builder: (context, categoryProvider, _) {
              final categories = ['All', ...categoryProvider.categories];

              if (_initialCategoryParam != null && categories.length > 1) {
                final match = categories.firstWhere(
                      (c) => c.toLowerCase() == _initialCategoryParam!.toLowerCase(),
                  orElse: () => 'All',
                );
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  setState(() {
                    _selectedCategory = match;
                    _initialCategoryParam = null;
                  });
                });
              }

              return Container(
                height: 60,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: categories.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final category = categories[index];
                    final isSelected = _selectedCategory == category;

                    return ChoiceChip(
                      label: Text(
                        category,
                        style: TextStyle(
                          color: isSelected ? Colors.black : Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      selected: isSelected,
                      selectedColor: AppTheme.primaryColor,
                      backgroundColor: Colors.grey[850],
                      onSelected: (_) {
                        setState(() => _selectedCategory = category);
                      },
                      labelPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    );
                  },
                ),
              );
            },
          ),

          const SizedBox(height: 8),

          // Product Grid
          Expanded(
            child: Consumer<ProductProvider>(
              builder: (context, productProvider, _) {
                if (productProvider.isLoading) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: AppTheme.primaryColor,
                    ),
                  );
                }

                final filteredProducts = _selectedCategory == 'All'
                    ? productProvider.products
                    : productProvider.products
                    .where((p) => p.category == _selectedCategory)
                    .toList();

                if (filteredProducts.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.inventory_2_outlined, size: 80, color: Colors.grey),
                        SizedBox(height: 16),
                        Text(
                          'No products found',
                          style: TextStyle(color: Colors.grey, fontSize: 18),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Check back later for new arrivals!',
                          style: TextStyle(color: Colors.grey, fontSize: 14),
                        ),
                      ],
                    ),
                  );
                }

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: GridView.builder(
                    physics: const BouncingScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 0.68,
                    ),
                    itemCount: filteredProducts.length,
                    itemBuilder: (context, index) {
                      final product = filteredProducts[index];
                      return _buildProductCard(product);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 1),
    );
  }

  Widget _buildProductCard(dynamic product) {
    return GestureDetector(
      onTap: () => context.push('/product/${product.id}'),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        decoration: BoxDecoration(
          color: AppTheme.cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppTheme.primaryColor.withOpacity(0.15),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product image
            Expanded(
              flex: 3,
              child: ClipRRect(
                borderRadius:
                const BorderRadius.vertical(top: Radius.circular(12)),
                child: ProductImageWidget(
                  imageUrl:
                  product.images.isNotEmpty ? product.images.first : '',
                  width: double.infinity,
                  height: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            // Product details
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.title ?? 'Untitled',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '₨${product.price?.toStringAsFixed(2) ?? '0.00'}',
                      style: TextStyle(
                        color: AppTheme.primaryColor,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    SizedBox(
                      width: double.infinity,
                      height: 30,
                      child: ElevatedButton(
                        onPressed: () {
                          context.read<CartProvider>().addToCart(product);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content:
                              Text('${product.title} added to cart'),
                              backgroundColor: AppTheme.primaryColor,
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryColor,
                          foregroundColor: Colors.black,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        child: const Text(
                          'Add to Cart',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    )
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


// class ProductsScreen extends StatefulWidget {
//   final String? initialCategory;
//   const ProductsScreen({super.key, this.initialCategory});
//
//   @override
//   State<ProductsScreen> createState() => _ProductsScreenState();
// }
//
// class _ProductsScreenState extends State<ProductsScreen> {
//   String _selectedCategory = 'All';
//   String? _initialCategoryParam;
//
//   @override
//   void initState() {
//     super.initState();
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       context.read<ProductProvider>().loadProducts();
//       context.read<CategoryProvider>().loadCategories();
//       // Use initial category passed by router (case-insensitive)
//       final fromQuery = widget.initialCategory;
//       if (fromQuery != null && fromQuery.isNotEmpty) {
//         _initialCategoryParam = fromQuery;
//       }
//     });
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.black,
//       appBar: AppBar(
//         backgroundColor: Colors.black,
//         foregroundColor: Colors.white,
//         elevation: 0,
//         toolbarHeight: 100,
//         title: const AppBarLogoWidget(),
//         leading: IconButton(
//           icon: const Icon(Icons.arrow_back),
//           onPressed: () => context.go('/'),
//         ),
//         actions: [
//           IconButton(
//             icon: const Icon(Icons.search),
//             onPressed: () => context.go('/search'),
//           ),
//           CartIconButton(onPressed: () => context.go('/cart')),
//         ],
//       ),
//       body: Column(
//         children: [
//           // Category Filter
//           Consumer<CategoryProvider>(
//             builder: (context, categoryProvider, child) {
//               final categories = ['All', ...categoryProvider.categories];
//               // Apply initial selection once categories are loaded
//               if (_initialCategoryParam != null && categories.length > 1) {
//                 final match = categories.firstWhere(
//                   (c) => c.toLowerCase() == _initialCategoryParam!.toLowerCase(),
//                   orElse: () => 'All',
//                 );
//                 if (match != _selectedCategory) {
//                   // Defer setState to avoid rebuild-in-build warnings
//                   WidgetsBinding.instance.addPostFrameCallback((_) {
//                     setState(() {
//                       _selectedCategory = match;
//                       _initialCategoryParam = null;
//                     });
//                   });
//                 } else {
//                   _initialCategoryParam = null;
//                 }
//               }
//               return Container(
//                 height: 50,
//                 padding: const EdgeInsets.symmetric(horizontal: 8),
//                 child: ListView.builder(
//                   scrollDirection: Axis.horizontal,
//                   itemCount: categories.length,
//                   itemBuilder: (context, index) {
//                     final category = categories[index];
//                     final isSelected = category == _selectedCategory;
//
//                     return Padding(
//                       padding: const EdgeInsets.only(right: 8),
//                       child: FilterChip(
//                         label: Text(
//                           category,
//                           style: TextStyle(
//                             color: isSelected ? Colors.black : Colors.white,
//                             fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
//                           ),
//                         ),
//                         selected: isSelected,
//                         onSelected: (selected) {
//                           setState(() {
//                             _selectedCategory = category;
//                           });
//                         },
//                         backgroundColor: Colors.grey[800],
//                         selectedColor: AppTheme.primaryColor,
//                         checkmarkColor: Colors.black,
//                       ),
//                     );
//                   },
//                 ),
//               );
//             },
//           ),
//
//           const SizedBox(height: 8),
//
//           // Products Grid
//           Expanded(
//             child: Consumer<ProductProvider>(
//               builder: (context, productProvider, child) {
//                 if (productProvider.isLoading) {
//                   return const Center(
//                     child: CircularProgressIndicator(
//                       color: AppTheme.primaryColor,
//                     ),
//                   );
//                 }
//
//                 // Filter products by category
//                 final filteredProducts = _selectedCategory == 'All'
//                     ? productProvider.products
//                     : productProvider.products
//                         .where((product) => product.category == _selectedCategory)
//                         .toList();
//
//                 if (filteredProducts.isEmpty) {
//                   return Center(
//                     child: Column(
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       children: [
//                         Icon(
//                           Icons.inventory_2,
//                           size: 64,
//                           color: Colors.grey[600],
//                         ),
//                         const SizedBox(height: 16),
//                         Text(
//                           _selectedCategory == 'All'
//                               ? 'No products available'
//                               : 'No products in $_selectedCategory category',
//                           style: TextStyle(
//                             color: Colors.grey[600],
//                             fontSize: 18,
//                           ),
//                         ),
//                       ],
//                     ),
//                   );
//                 }
//
//                 return Padding(
//                   padding: const EdgeInsets.symmetric(horizontal: 8),
//                   child: GridView.builder(
//                     gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
//                       crossAxisCount: 2,
//                       childAspectRatio: 0.65,
//                       crossAxisSpacing: 8,
//                       mainAxisSpacing: 8,
//                     ),
//                     itemCount: filteredProducts.length,
//                     itemBuilder: (context, index) {
//                       final product = filteredProducts[index];
//                       return _buildProductCard(product);
//                     },
//                   ),
//                 );
//               },
//             ),
//           ),
//         ],
//       ),
//       bottomNavigationBar: const AppBottomNav(currentIndex: 1),
//     );
//   }
//
//   Widget _buildProductCard(dynamic product) {
//     return GestureDetector(
//       onTap: () => context.go('/product/${product.id}'),
//       child: Container(
//         decoration: BoxDecoration(
//           color: AppTheme.cardColor,
//           borderRadius: BorderRadius.circular(12),
//           border: Border.all(
//             color: AppTheme.primaryColor.withOpacity(0.2),
//             width: 1,
//           ),
//         ),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             // Product Images
//             Expanded(
//               flex: 3,
//               child: Stack(
//                 children: [
//                   ClipRRect(
//                     borderRadius: const BorderRadius.vertical(
//                       top: Radius.circular(12),
//                     ),
//                     child: ProductImageWidget(
//                       imageUrl: product.images.isNotEmpty ? product.images.first : '',
//                       width: double.infinity,
//                       height: double.infinity,
//                       fit: BoxFit.cover,
//                     ),
//                   ),
//                   // Multiple images indicator
//                   if (product.images.length > 1)
//                     Positioned(
//                       top: 8,
//                       right: 8,
//                       child: Container(
//                         padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
//                         decoration: BoxDecoration(
//                           color: Colors.black.withOpacity(0.7),
//                           borderRadius: BorderRadius.circular(10),
//                         ),
//                         child: Row(
//                           mainAxisSize: MainAxisSize.min,
//                           children: [
//                             const Icon(
//                               Icons.photo_library,
//                               color: Colors.white,
//                               size: 12,
//                             ),
//                             const SizedBox(width: 3),
//                             Text(
//                               '${product.images.length}',
//                               style: const TextStyle(
//                                 color: Colors.white,
//                                 fontSize: 10,
//                                 fontWeight: FontWeight.bold,
//                               ),
//                             ),
//                           ],
//                         ),
//                       ),
//                     ),
//                   // Image navigation dots
//                   if (product.images.length > 1)
//                     Positioned(
//                       bottom: 8,
//                       left: 0,
//                       right: 0,
//                       child: Row(
//                         mainAxisAlignment: MainAxisAlignment.center,
//                         children: List.generate(
//                           product.images.length,
//                           (index) => Container(
//                             margin: const EdgeInsets.symmetric(horizontal: 1.5),
//                             width: 4,
//                             height: 4,
//                             decoration: BoxDecoration(
//                               shape: BoxShape.circle,
//                               color: index == 0
//                                   ? Colors.white
//                                   : Colors.white.withOpacity(0.5),
//                             ),
//                           ),
//                         ),
//                       ),
//                     ),
//                 ],
//               ),
//             ),
//
//             // Product Details
//             Expanded(
//               flex: 2,
//               child: Padding(
//                 padding: const EdgeInsets.all(6),
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     Flexible(
//                       child: Text(
//                         product.title,
//                         style: const TextStyle(
//                           color: Colors.white,
//                           fontSize: 11,
//                           fontWeight: FontWeight.w500,
//                         ),
//                         maxLines: 2,
//                         overflow: TextOverflow.ellipsis,
//                       ),
//                     ),
//                     const SizedBox(height: 2),
//                     Row(
//                       mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                       children: [
//                         Text(
//                           '₨${product.price?.toStringAsFixed(2) ?? '0.00'}',
//                           style: TextStyle(
//                             color: AppTheme.primaryColor,
//                             fontSize: 12,
//                             fontWeight: FontWeight.bold,
//                           ),
//                         ),
//                         Text(
//                           'Size: ${product.size ?? ''}',
//                           style: const TextStyle(
//                             color: Colors.white,
//                             fontSize: 10,
//                             fontWeight: FontWeight.w500,
//                           ),
//                         ),
//                       ],
//                     ),
//                     const SizedBox(height: 4),
//                     SizedBox(
//                       width: double.infinity,
//                       child: ElevatedButton(
//                         onPressed: () {
//                           context.read<CartProvider>().addToCart(product);
//                           ScaffoldMessenger.of(context).showSnackBar(
//                             SnackBar(
//                               content: Text('${product.title} added to cart'),
//                               backgroundColor: AppTheme.primaryColor,
//                               duration: const Duration(seconds: 2),
//                             ),
//                           );
//                         },
//                         style: ElevatedButton.styleFrom(
//                           backgroundColor: AppTheme.primaryColor,
//                           foregroundColor: Colors.black,
//                           padding: const EdgeInsets.symmetric(vertical: 6),
//                           shape: RoundedRectangleBorder(
//                             borderRadius: BorderRadius.circular(6),
//                           ),
//                         ),
//                         child: const Text(
//                           'Add to Cart',
//                           style: TextStyle(
//                             fontSize: 9,
//                             fontWeight: FontWeight.bold,
//                           ),
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
