import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:sasta_bazar/core/routes/app_router.dart';
import '../../core/providers/product_provider.dart';
import '../../core/providers/category_provider.dart';
import '../../core/providers/cart_provider.dart';
import '../../core/providers/reel_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/product_image_widget.dart';
import '../../core/widgets/app_bar_logo_widget.dart';
import '../../core/widgets/cart_icon_button.dart';
import '../../core/widgets/app_bottom_nav.dart';
import '../../core/widgets/reel_video_widget.dart';
import '../../core/providers/banner_provider.dart';


class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProductProvider>().loadProducts();
      context.read<CategoryProvider>().loadCategories();
      context.read<ReelProvider>().loadReels();
      context.read<BannerProvider>().loadBanners();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const AppBarLogoWidget(),
        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: Colors.white),
            onPressed: () => context.push(AppRoutesConst.search),
          ),
          CartIconButton(onPressed: () => context.push(AppRoutesConst.cart)),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          context.read<ProductProvider>().loadProducts();
          context.read<BannerProvider>().loadBanners();
        },
        color: AppTheme.primaryColor,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildBannerSection(),
              _buildSectionHeader('Categories'),
              _buildCategorySection(),
              _buildSectionHeader('Latest Reels', viewAllRoute: '/reels-section'),
              _buildReelsSection(),
              _buildSectionHeader('Featured Products', viewAllRoute: '/products'),
              _buildProductSection(),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
      bottomNavigationBar: AppBottomNav(currentIndex: _currentIndex),
    );
  }

  // 🔹 Banners
  Widget _buildBannerSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Consumer<BannerProvider>(
        builder: (context, bannerProvider, _) {
          if (bannerProvider.isLoading) {
            return const SizedBox(
              height: 180,
              child: Center(
                child: CircularProgressIndicator(color: Colors.amber),
              ),
            );
          }

          final banners = bannerProvider.banners;
          if (banners.isEmpty) return const SizedBox.shrink();

          return SizedBox(
            height: 180,
            child: PageView.builder(
              controller: PageController(viewportFraction: 0.9),
              itemCount: banners.length,
              itemBuilder: (context, index) {
                final b = banners[index];
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.25),
                        blurRadius: 10,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.hardEdge,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ProductImageWidget(imageUrl: b.imageURL, fit: BoxFit.cover),
                      Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.center,
                            colors: [
                              Colors.black54,
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        left: 16,
                        bottom: 16,
                        right: 16,
                        child: Text(
                          b.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            shadows: [
                              Shadow(
                                blurRadius: 4,
                                color: Colors.black,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  // 🔹 Section Headers
  Widget _buildSectionHeader(String title, {String? viewAllRoute}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
          if (viewAllRoute != null)
            GestureDetector(
              onTap: () => context.push(viewAllRoute),
              child: Text(
                'View All',
                style: TextStyle(
                  color: AppTheme.primaryColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // 🔹 Category Section
  Widget _buildCategorySection() {
    return SizedBox(
      height: 100,
      child: Consumer<CategoryProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator(color: Colors.amber));
          }

          if (provider.categories.isEmpty) {
            return const Center(
              child: Text('No categories yet', style: TextStyle(color: Colors.grey)),
            );
          }

          return ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemBuilder: (context, index) {
              final c = provider.categories[index];
              return GestureDetector(
                onTap: () => context.push('/products?category=${c.toLowerCase()}'),
                child: Column(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        gradient: LinearGradient(
                          colors: [
                            AppTheme.primaryColor.withOpacity(0.8),
                            Colors.deepPurpleAccent.withOpacity(0.8),
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.3),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                      child: const Icon(Icons.category, color: Colors.white, size: 28),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      c,
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  ],
                ),
              );
            },
            separatorBuilder: (_, __) => const SizedBox(width: 16),
            itemCount: provider.categories.length,
          );
        },
      ),
    );
  }

  // 🔹 Reels Section
  Widget _buildReelsSection() {
    return Consumer<ReelProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator(color: Colors.amber));
        }

        if (provider.reels.isEmpty) {
          return const Center(
            child: Text('No reels available', style: TextStyle(color: Colors.grey)),
          );
        }

        return SizedBox(
          height: 180,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: provider.reels.length,
            itemBuilder: (context, i) {
              final reel = provider.reels[i];
              return Container(
                width: 150,
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: Colors.white10,
                  border: Border.all(color: Colors.white12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                clipBehavior: Clip.hardEdge,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ReelVideoWidget(
                      videoUrl: reel.videoUrl ?? '',
                      thumbnailUrl: reel.thumbnailUrl,
                      fit: BoxFit.cover,
                      autoPlay: false,
                      showControls: false,
                    ),
                    Align(
                      alignment: Alignment.bottomLeft,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(8),
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [Colors.black54, Colors.transparent],
                          ),
                        ),
                        child: Text(
                          reel.title ?? '',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  // 🔹 Product Grid
  Widget _buildProductSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Consumer<ProductProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator(color: Colors.amber));
          }

          if (provider.products.isEmpty) {
            return const Center(
              child: Text('No products available', style: TextStyle(color: Colors.grey)),
            );
          }

          return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 0.72,
            ),
            itemCount: provider.products.length,
            itemBuilder: (context, index) {
              final product = provider.products[index];
              return GestureDetector(
                onTap: () => context.push('/product/${product.id}'),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white10,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.25),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                          child: ProductImageWidget(
                            imageUrl: product.images.first,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              product.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '₨${product.price.toStringAsFixed(2)}',
                              style: TextStyle(
                                color: AppTheme.primaryColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}




// class HomeScreen extends StatefulWidget {
//   const HomeScreen({super.key});
//
//   @override
//   State<HomeScreen> createState() => _HomeScreenState();
// }
//
// class _HomeScreenState extends State<HomeScreen> {
//   int _currentIndex = 0;
//
//   @override
//   void initState() {
//     super.initState();
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       context.read<ProductProvider>().loadProducts();
//       context.read<CategoryProvider>().loadCategories();
//       context.read<ReelProvider>().loadReels();
//       context.read<BannerProvider>().loadBanners();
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
//         centerTitle: true,
//         title: const AppBarLogoWidget(),
//         actions: [
//           IconButton(
//             icon: const Icon(Icons.search, color: Colors.white),
//             onPressed: () => context.push(AppRoutesConst.search),
//           ),
//           CartIconButton(onPressed: () => context.push(AppRoutesConst.cart)),
//         ],
//       ),
//       body: RefreshIndicator(
//         onRefresh: () async {
//           context.read<ProductProvider>().loadProducts();
//           context.read<BannerProvider>().loadBanners();
//         },
//         color: AppTheme.primaryColor,
//         child: SingleChildScrollView(
//           physics: const BouncingScrollPhysics(),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               _buildBannerSection(),
//               _buildSectionTitle('Categories'),
//               _buildCategorySection(),
//               _buildSectionTitle('Latest Reels', viewAllRoute: '/reels-section'),
//               _buildReelsSection(),
//               _buildSectionTitle('Featured Products', viewAllRoute: '/products'),
//               _buildProductSection(),
//               const SizedBox(height: 24),
//             ],
//           ),
//         ),
//       ),
//       bottomNavigationBar: AppBottomNav(currentIndex: _currentIndex),
//     );
//   }
//
//   // 🔹 Banner Section with gradient overlay
//   Widget _buildBannerSection() {
//     return Padding(
//       padding: const EdgeInsets.symmetric(vertical: 12),
//       child: Consumer<BannerProvider>(
//         builder: (context, bannerProvider, _) {
//           if (bannerProvider.isLoading) {
//             return const SizedBox(
//               height: 180,
//               child: Center(
//                 child: CircularProgressIndicator(color: Colors.amber),
//               ),
//             );
//           }
//
//           final banners = bannerProvider.banners;
//           if (banners.isEmpty) return const SizedBox.shrink();
//
//           return SizedBox(
//             height: 180,
//             child: PageView.builder(
//               controller: PageController(viewportFraction: 0.92),
//               itemCount: banners.length,
//               itemBuilder: (context, index) {
//                 final b = banners[index];
//                 return Container(
//                   margin: const EdgeInsets.symmetric(horizontal: 8),
//                   decoration: BoxDecoration(
//                     borderRadius: BorderRadius.circular(16),
//                     boxShadow: [
//                       BoxShadow(
//                         color: Colors.black.withOpacity(0.3),
//                         blurRadius: 8,
//                         offset: const Offset(0, 4),
//                       ),
//                     ],
//                   ),
//                   clipBehavior: Clip.hardEdge,
//                   child: Stack(
//                     fit: StackFit.expand,
//                     children: [
//                       ProductImageWidget(
//                         imageUrl: b.imageURL,
//                         fit: BoxFit.cover,
//                       ),
//                       Container(
//                         decoration: BoxDecoration(
//                           gradient: LinearGradient(
//                             begin: Alignment.bottomCenter,
//                             end: Alignment.center,
//                             colors: [
//                               Colors.black.withOpacity(0.6),
//                               Colors.transparent,
//                             ],
//                           ),
//                         ),
//                       ),
//                       Positioned(
//                         left: 16,
//                         bottom: 16,
//                         right: 16,
//                         child: Text(
//                           b.title,
//                           style: const TextStyle(
//                             color: Colors.white,
//                             fontSize: 18,
//                             fontWeight: FontWeight.bold,
//                           ),
//                         ),
//                       ),
//                     ],
//                   ),
//                 );
//               },
//             ),
//           );
//         },
//       ),
//     );
//   }
//
//   // 🔹 Reusable Section Header
//   Widget _buildSectionTitle(String title, {String? viewAllRoute}) {
//     return Padding(
//       padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//       child: Row(
//         mainAxisAlignment: MainAxisAlignment.spaceBetween,
//         children: [
//           Text(
//             title,
//             style: const TextStyle(
//               color: Colors.white,
//               fontSize: 18,
//               fontWeight: FontWeight.bold,
//             ),
//           ),
//           if (viewAllRoute != null)
//             TextButton(
//               onPressed: () => context.push(viewAllRoute),
//               child: Text(
//                 'View All',
//                 style: TextStyle(color: AppTheme.primaryColor),
//               ),
//             ),
//         ],
//       ),
//     );
//   }
//
//   // 🔹 Categories
//   Widget _buildCategorySection() {
//     return SizedBox(
//       height: 90,
//       child: Consumer<CategoryProvider>(
//         builder: (context, provider, _) {
//           if (provider.isLoading) {
//             return const Center(
//               child: CircularProgressIndicator(color: Colors.amber),
//             );
//           }
//
//           if (provider.categories.isEmpty) {
//             return const Center(
//               child: Text('No categories yet', style: TextStyle(color: Colors.grey)),
//             );
//           }
//
//           return ListView.separated(
//             scrollDirection: Axis.horizontal,
//             padding: const EdgeInsets.symmetric(horizontal: 16),
//             itemBuilder: (context, index) {
//               final c = provider.categories[index];
//               return GestureDetector(
//                 onTap: () => context.push('/products?category=${c.toLowerCase()}'),
//                 child: Column(
//                   children: [
//                     Container(
//                       width: 60,
//                       height: 60,
//                       decoration: BoxDecoration(
//                         color: Colors.white10,
//                         borderRadius: BorderRadius.circular(16),
//                         border: Border.all(color: AppTheme.primaryColor.withOpacity(0.2)),
//                       ),
//                       child: Icon(Icons.category, color: AppTheme.primaryColor),
//                     ),
//                     const SizedBox(height: 6),
//                     Text(
//                       c,
//                       style: const TextStyle(color: Colors.white, fontSize: 12),
//                     ),
//                   ],
//                 ),
//               );
//             },
//             separatorBuilder: (_, __) => const SizedBox(width: 12),
//             itemCount: provider.categories.length,
//           );
//         },
//       ),
//     );
//   }
//
//   // 🔹 Reels
//   Widget _buildReelsSection() {
//     return Consumer<ReelProvider>(
//       builder: (context, provider, _) {
//         if (provider.isLoading) {
//           return const Center(
//             child: CircularProgressIndicator(color: Colors.amber),
//           );
//         }
//
//         if (provider.reels.isEmpty) {
//           return const Center(
//             child: Text('No reels available', style: TextStyle(color: Colors.grey)),
//           );
//         }
//
//         return SizedBox(
//           height: 180,
//           child: ListView.builder(
//             scrollDirection: Axis.horizontal,
//             padding: const EdgeInsets.symmetric(horizontal: 16),
//             itemCount: provider.reels.length,
//             itemBuilder: (context, i) {
//               final reel = provider.reels[i];
//               return Container(
//                 width: 140,
//                 margin: const EdgeInsets.only(right: 12),
//                 decoration: BoxDecoration(
//                   color: Colors.white10,
//                   borderRadius: BorderRadius.circular(16),
//                   border: Border.all(color: Colors.white12),
//                 ),
//                 clipBehavior: Clip.hardEdge,
//                 child: Stack(
//                   fit: StackFit.expand,
//                   children: [
//                     ReelVideoWidget(
//                       videoUrl: reel.videoUrl ?? '',
//                       thumbnailUrl: reel.thumbnailUrl,
//                       fit: BoxFit.cover,
//                       autoPlay: false,
//                       showControls: false,
//                     ),
//                     Align(
//                       alignment: Alignment.bottomLeft,
//                       child: Container(
//                         width: double.infinity,
//                         padding: const EdgeInsets.all(8),
//                         decoration: const BoxDecoration(
//                           gradient: LinearGradient(
//                             begin: Alignment.bottomCenter,
//                             end: Alignment.topCenter,
//                             colors: [Colors.black54, Colors.transparent],
//                           ),
//                         ),
//                         child: Text(
//                           reel.title ?? '',
//                           style: const TextStyle(color: Colors.white, fontSize: 12),
//                           maxLines: 1,
//                           overflow: TextOverflow.ellipsis,
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//               );
//             },
//           ),
//         );
//       },
//     );
//   }
//
//   // 🔹 Products Grid
//   Widget _buildProductSection() {
//     return Padding(
//       padding: const EdgeInsets.symmetric(horizontal: 16),
//       child: Consumer<ProductProvider>(
//         builder: (context, provider, _) {
//           if (provider.isLoading) {
//             return const Center(child: CircularProgressIndicator(color: Colors.amber));
//           }
//
//           if (provider.products.isEmpty) {
//             return const Center(
//               child: Text('No products available', style: TextStyle(color: Colors.grey)),
//             );
//           }
//
//           return GridView.builder(
//             shrinkWrap: true,
//             physics: const NeverScrollableScrollPhysics(),
//             gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
//               crossAxisCount: 2,
//               mainAxisSpacing: 12,
//               crossAxisSpacing: 12,
//               childAspectRatio: 0.75,
//             ),
//             itemCount: provider.products.length,
//             itemBuilder: (context, index) {
//               final product = provider.products[index];
//               return GestureDetector(
//                 onTap: () => context.push('/product/${product.id}'),
//                 child: Container(
//                   decoration: BoxDecoration(
//                     color: Colors.white10,
//                     borderRadius: BorderRadius.circular(12),
//                     border: Border.all(color: Colors.white12),
//                   ),
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Expanded(
//                         child: ClipRRect(
//                           borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
//                           child: ProductImageWidget(
//                             imageUrl: product.images.first,
//                             fit: BoxFit.cover,
//                           ),
//                         ),
//                       ),
//                       Padding(
//                         padding: const EdgeInsets.all(8),
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Text(
//                               product.title,
//                               maxLines: 1,
//                               overflow: TextOverflow.ellipsis,
//                               style: const TextStyle(
//                                 color: Colors.white,
//                                 fontWeight: FontWeight.bold,
//                               ),
//                             ),
//                             Text(
//                               '₨${product.price.toStringAsFixed(2)}',
//                               style: TextStyle(
//                                 color: AppTheme.primaryColor,
//                                 fontWeight: FontWeight.bold,
//                               ),
//                             ),
//                           ],
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//               );
//             },
//           );
//         },
//       ),
//     );
//   }
// }


// class HomeScreen extends StatefulWidget {
//   const HomeScreen({super.key});
//
//   @override
//   State<HomeScreen> createState() => _HomeScreenState();
// }
//
// class _HomeScreenState extends State<HomeScreen> {
//   int _currentIndex = 0;
//
//   @override
//   void initState() {
//     super.initState();
//     // Load products and reels when screen initializes
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       context.read<ProductProvider>().loadProducts();
//       context.read<CategoryProvider>().loadCategories();
//       context.read<ReelProvider>().loadReels();
//       context.read<BannerProvider>().loadBanners();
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
//         toolbarHeight: 100, // Larger logo area
//         title: const AppBarLogoWidget(),
//         actions: [
//           IconButton(
//             icon: const Icon(Icons.search),
//             onPressed: () => context.go('/search'),
//           ),
//           CartIconButton(onPressed: () => context.go('/cart')),
//         ],
//       ),
//       body: SingleChildScrollView(
//         child: Column(
//           children: [
//             // Banner Section (dynamic from Firestore)
//             Padding(
//               padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//               child: Consumer<BannerProvider>(
//                 builder: (context, bannerProvider, child) {
//                   if (bannerProvider.isLoading) {
//                     return Container(
//                       height: 180,
//                       alignment: Alignment.center,
//                       child: const CircularProgressIndicator(color: Colors.amber),
//                     );
//                   }
//                   if (bannerProvider.banners.isEmpty) {
//                     return const SizedBox.shrink();
//                   }
//                   return SizedBox(
//                     height: 180,
//                     child: PageView.builder(
//                       itemCount: bannerProvider.banners.length,
//                       controller: PageController(viewportFraction: 0.95),
//                       itemBuilder: (context, index) {
//                         final b = bannerProvider.banners[index];
//                         return Container(
//                           margin: const EdgeInsets.only(right: 8),
//                           decoration: BoxDecoration(
//                             borderRadius: BorderRadius.circular(16),
//                             color: Colors.grey[900],
//                           ),
//                           clipBehavior: Clip.antiAlias,
//                           child: Stack(
//                             fit: StackFit.expand,
//                             children: [
//                               ProductImageWidget(
//                                 imageUrl: b.imageURL,
//                                 width: double.infinity,
//                                 height: double.infinity,
//                                 fit: BoxFit.cover,
//                               ),
//                               Positioned(
//                                 left: 12,
//                                 bottom: 12,
//                                 right: 12,
//                                 child: Text(
//                                   b.title,
//                                   style: const TextStyle(
//                                     color: Colors.white,
//                                     fontWeight: FontWeight.bold,
//                                     shadows: [
//                                       Shadow(
//                                         color: Colors.black45,
//                                         offset: Offset(0, 1),
//                                         blurRadius: 3,
//                                       ),
//                                     ],
//                                   ),
//                                 ),
//                               ),
//                             ],
//                           ),
//                         );
//                       },
//                     ),
//                   );
//                 },
//               ),
//             ),
//
//             // Categories Section
//             Padding(
//               padding: const EdgeInsets.symmetric(horizontal: 16),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Text(
//                     'Categories',
//                     style: AppTheme.headingStyle.copyWith(
//                       fontSize: 18,
//                       color: Colors.white,
//                     ),
//                   ),
//                   const SizedBox(height: 12),
//                   SizedBox(
//                     height: 80,
//                     child: Consumer<CategoryProvider>(
//                       builder: (context, categoryProvider, child) {
//                         final categories = categoryProvider.categories;
//                         if (categoryProvider.isLoading) {
//                           return const Center(
//                             child: CircularProgressIndicator(color: Colors.amber),
//                           );
//                         }
//                         if (categories.isEmpty) {
//                           return const Center(
//                             child: Text('No categories yet', style: TextStyle(color: Colors.grey)),
//                           );
//                         }
//                         return ListView.separated(
//                           scrollDirection: Axis.horizontal,
//                           itemCount: categories.length,
//                           separatorBuilder: (_, __) => const SizedBox(width: 12),
//                           itemBuilder: (context, index) {
//                             final title = categories[index];
//                             return _buildCategoryCard(title, Icons.label, AppTheme.primaryColor);
//                           },
//                         );
//                       },
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//
//             const SizedBox(height: 16),
//
//             // Reels Section
//             Padding(
//               padding: const EdgeInsets.symmetric(horizontal: 16),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Row(
//                     mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                     children: [
//                       Text(
//                         'Latest Reels',
//                         style: AppTheme.headingStyle.copyWith(
//                           fontSize: 18,
//                           color: Colors.white,
//                         ),
//                       ),
//                        TextButton(
//                          onPressed: () {
//                            context.go('/reels-section');
//                          },
//                         child: Text(
//                           'View All',
//                           style: TextStyle(color: AppTheme.primaryColor),
//                         ),
//                       ),
//                     ],
//                   ),
//                   const SizedBox(height: 12),
//                   Consumer<ReelProvider>(
//                     builder: (context, reelProvider, child) {
//                       if (reelProvider.isLoading) {
//                         return const SizedBox(
//                           height: 180,
//                           child: Center(
//                             child: CircularProgressIndicator(color: Colors.amber),
//                           ),
//                         );
//                       }
//
//                       if (reelProvider.reels.isEmpty) {
//                         return Container(
//                           height: 180,
//                           decoration: BoxDecoration(
//                             color: Colors.grey[800],
//                             borderRadius: BorderRadius.circular(12),
//                           ),
//                           child: const Center(
//                             child: Column(
//                               mainAxisAlignment: MainAxisAlignment.center,
//                               children: [
//                                 Icon(Icons.videocam_off, size: 48, color: Colors.grey),
//                                 SizedBox(height: 12),
//                                 Text(
//                                   'No reels available',
//                                   style: TextStyle(color: Colors.grey, fontSize: 16),
//                                 ),
//                               ],
//                             ),
//                           ),
//                         );
//                       }
//
//                       return SizedBox(
//                         height: 180,
//                         child: ListView.builder(
//                           scrollDirection: Axis.horizontal,
//                           itemCount: reelProvider.reels.length,
//                           itemBuilder: (context, index) {
//                             final reel = reelProvider.reels[index];
//                             return Container(
//                               width: 150,
//                               margin: const EdgeInsets.only(right: 12),
//                               child: _buildReelCard(reel),
//                             );
//                           },
//                         ),
//                       );
//                     },
//                   ),
//                 ],
//               ),
//             ),
//
//             const SizedBox(height: 16),
//
//             // Products Section
//             Padding(
//               padding: const EdgeInsets.symmetric(horizontal: 16),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Row(
//                     mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                     children: [
//                       Text(
//                         'Featured Products',
//                         style: AppTheme.headingStyle.copyWith(
//                           fontSize: 18,
//                           color: Colors.white,
//                         ),
//                       ),
//                       TextButton(
//                         onPressed: () => context.go('/products'),
//                         child: Text(
//                           'View All',
//                           style: TextStyle(color: AppTheme.primaryColor),
//                         ),
//                       ),
//                     ],
//                   ),
//                   const SizedBox(height: 12),
//                   Consumer<ProductProvider>(
//                     builder: (context, productProvider, child) {
//                       if (productProvider.isLoading) {
//                         return const SizedBox(
//                           height: 300,
//                           child: Center(
//                             child: CircularProgressIndicator(color: Colors.amber),
//                           ),
//                         );
//                       }
//
//                       if (productProvider.products.isEmpty) {
//                         return SizedBox(
//                           height: 200,
//                           child: Center(
//                             child: Column(
//                               mainAxisSize: MainAxisSize.min,
//                               children: const [
//                                 Icon(Icons.inventory_2, size: 48, color: Colors.grey),
//                                 SizedBox(height: 12),
//                                 Text(
//                                   'No products available',
//                                   style: TextStyle(color: Colors.grey, fontSize: 16),
//                                 ),
//                               ],
//                             ),
//                           ),
//                         );
//                       }
//
//                       return SizedBox(
//                         height: 500, // fixed height for GridView inside scroll
//                         child: GridView.builder(
//                           physics: const NeverScrollableScrollPhysics(),
//                           gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
//                             crossAxisCount: 2,
//                             childAspectRatio: 0.75,
//                             crossAxisSpacing: 12,
//                             mainAxisSpacing: 12,
//                           ),
//                           itemCount: productProvider.products.length,
//                           itemBuilder: (context, index) {
//                             final product = productProvider.products[index];
//                             return _buildProductCard(product);
//                           },
//                         ),
//                       );
//                     },
//                   ),
//                 ],
//               ),
//             ),
//
//             const SizedBox(height: 20), // Bottom padding
//           ],
//         ),
//       ),
//       bottomNavigationBar: AppBottomNav(currentIndex: _currentIndex),
//     );
//   }
//
//   // Category card widget
//   Widget _buildCategoryCard(String title, IconData icon, Color color) {
//     return GestureDetector(
//       onTap: () => context.go('/products?category=${title.toLowerCase()}'),
//       child: Container(
//         width: 70,
//         margin: const EdgeInsets.only(right: 12),
//         child: Column(
//           children: [
//             Container(
//               width: 50,
//               height: 50,
//               decoration: BoxDecoration(
//                 color: color.withValues(alpha: 0.2),
//                 borderRadius: BorderRadius.circular(10),
//               ),
//               child: Icon(icon, color: color, size: 24),
//             ),
//             const SizedBox(height: 6),
//             Text(
//               title,
//               style: const TextStyle(color: Colors.white, fontSize: 11),
//               textAlign: TextAlign.center,
//               maxLines: 1,
//               overflow: TextOverflow.ellipsis,
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//   // Product card widget
//   Widget _buildProductCard(dynamic product) {
//     return GestureDetector(
//       onTap: () => context.go('/product/${product.id}'),
//       child: Container(
//         decoration: BoxDecoration(
//           color: AppTheme.cardColor,
//           borderRadius: BorderRadius.circular(10),
//         ),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             // Product Image
//             Expanded(
//               flex: 3,
//               child: ClipRRect(
//                 borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
//                 child: ProductImageWidget(
//                   imageUrl: product.images.isNotEmpty ? product.images.first : '',
//                   width: double.infinity,
//                   height: double.infinity,
//                   fit: BoxFit.cover,
//                   borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
//                 ),
//               ),
//             ),
//             // Product Info
//             Expanded(
//               flex: 2,
//               child: Padding(
//                 padding: const EdgeInsets.all(8),
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     Text(
//                       product.title ?? 'Product Name',
//                       style: const TextStyle(
//                         color: Colors.white,
//                         fontSize: 12,
//                         fontWeight: FontWeight.bold,
//                       ),
//                       maxLines: 2,
//                       overflow: TextOverflow.ellipsis,
//                     ),
//                     const SizedBox(height: 2),
//                     Text(
//                       '₨${product.price?.toStringAsFixed(2) ?? '0.00'}',
//                       style: TextStyle(
//                         color: AppTheme.primaryColor,
//                         fontSize: 14,
//                         fontWeight: FontWeight.bold,
//                       ),
//                     ),
//                     const SizedBox(height: 4),
//                     Expanded(
//                       child: Align(
//                         alignment: Alignment.bottomCenter,
//                         child: SizedBox(
//                           width: double.infinity,
//                           height: 28,
//                           child: ElevatedButton(
//                             onPressed: () {
//                               context.read<CartProvider>().addToCart(product);
//                               ScaffoldMessenger.of(context).showSnackBar(
//                                 SnackBar(
//                                   content: Text('${product.title} added to cart'),
//                                   backgroundColor: AppTheme.primaryColor,
//                                 ),
//                               );
//                             },
//                             style: ElevatedButton.styleFrom(
//                               backgroundColor: AppTheme.primaryColor,
//                               foregroundColor: Colors.black,
//                               padding: const EdgeInsets.symmetric(vertical: 4),
//                               shape: RoundedRectangleBorder(
//                                 borderRadius: BorderRadius.circular(6),
//                               ),
//                             ),
//                             child: const Text('Add to Cart', style: TextStyle(fontSize: 10)),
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
//
//   // Reel card widget
//   Widget _buildReelCard(dynamic reel) {
//     return GestureDetector(
//       onTap: () {
//         // TODO: Navigate to reel detail
//       },
//       child: Container(
//         height: 180,
//         decoration: BoxDecoration(
//           color: AppTheme.cardColor,
//           borderRadius: BorderRadius.circular(12),
//         ),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             // Video
//             Expanded(
//               child: ClipRRect(
//                 borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
//                 child: ReelVideoWidget(
//                   videoUrl: reel.videoUrl ?? '',
//                   thumbnailUrl: reel.thumbnailUrl,
//                   fit: BoxFit.cover,
//                   borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
//                   autoPlay: false,
//                   showControls: false,
//                 ),
//               ),
//             ),
//             // Info
//             Container(
//               height: 40,
//               padding: const EdgeInsets.all(2),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 mainAxisAlignment: MainAxisAlignment.center,
//                 children: [
//                   Text(
//                     reel.title ?? 'Reel Title',
//                     style: const TextStyle(
//                       color: Colors.white,
//                       fontSize: 9,
//                       fontWeight: FontWeight.bold,
//                     ),
//                     maxLines: 1,
//                     overflow: TextOverflow.ellipsis,
//                   ),
//                   const SizedBox(height: 1),
//                   Text(
//                     reel.description ?? 'Reel description',
//                     style: const TextStyle(color: Colors.grey, fontSize: 7),
//                     maxLines: 1,
//                     overflow: TextOverflow.ellipsis,
//                   ),
//                   const SizedBox(height: 1),
//                   Row(
//                     children: [
//                       Icon(Icons.play_circle_outline,
//                           color: AppTheme.primaryColor, size: 10),
//                       const SizedBox(width: 1),
//                       Text(
//                         'Watch',
//                         style: TextStyle(
//                           color: AppTheme.primaryColor,
//                           fontSize: 7,
//                           fontWeight: FontWeight.bold,
//                         ),
//                       ),
//                     ],
//                   ),
//                 ],
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
