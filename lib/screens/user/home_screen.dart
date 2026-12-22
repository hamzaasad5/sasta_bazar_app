import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers/product_provider.dart';
import '../../core/providers/category_provider.dart';
import '../../core/providers/reel_provider.dart';
import '../../core/providers/banner_provider.dart';
import '../../core/models/product_model.dart';
import '../../core/routes/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/product_image_widget.dart';
import '../../core/widgets/app_bar_logo_widget.dart';
import '../../core/widgets/cart_icon_button.dart';
import '../../core/widgets/app_bottom_nav.dart';
import '../../core/widgets/shop_widgets.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _bannerController = PageController();
  int _bannerIndex = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadInitial();
    });
  }

  Future<void> _loadInitial() => Future.wait([
        context.read<ProductProvider>().ensureLoaded(),
        context.read<CategoryProvider>().ensureLoaded(),
        context.read<ReelProvider>().ensureLoaded(),
        context.read<BannerProvider>().ensureLoaded(),
      ]);
  Future<void> _refresh() => Future.wait([
        context.read<ProductProvider>().loadProducts(),
        context.read<CategoryProvider>().loadCategories(),
        context.read<ReelProvider>().loadReels(),
        context.read<BannerProvider>().loadBanners(),
      ]);
  @override
  void dispose() {
    _bannerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          centerTitle: false,
          toolbarHeight: 76,
          title: const AppBarLogoWidget(),
          actions: [
            IconButton(
                tooltip: 'Search',
                icon: const Icon(Icons.search_rounded),
                onPressed: () => context.push(AppRoutesConst.search)),
            CartIconButton(onPressed: () => context.go(AppRoutesConst.cart)),
            const SizedBox(width: 12)
          ],
        ),
        body: SafeArea(
            top: false,
            bottom: false,
            child: Center(
                child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: RefreshIndicator(
                  onRefresh: _refresh,
                  child: CustomScrollView(
                    physics: const BouncingScrollPhysics(
                        parent: AlwaysScrollableScrollPhysics()),
                    cacheExtent: 480,
                    slivers: [
                      SliverToBoxAdapter(
                          child: Padding(
                              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('THE SASTA BAZAR EDIT',
                                        style: TextStyle(
                                            color: AppTheme.primaryColor,
                                            fontSize: 10,
                                            letterSpacing: 2.8,
                                            fontWeight: FontWeight.w600)),
                                    const SizedBox(height: 10),
                                    const Text(
                                        'Good finds.\nGreat everyday value.',
                                        style: TextStyle(
                                            fontSize: 34,
                                            height: 1.15,
                                            letterSpacing: -1.3,
                                            fontWeight: FontWeight.w700)),
                                    const SizedBox(height: 12),
                                    const Text(
                                        'Find your next favourite, right here.',
                                        style: TextStyle(
                                            color: AppTheme.textSecondaryColor,
                                            fontSize: 13)),
                                    const SizedBox(height: 24),
                                    Material(
                                        color: AppTheme.surfaceColor,
                                        borderRadius: BorderRadius.circular(18),
                                        child: InkWell(
                                            borderRadius:
                                                BorderRadius.circular(18),
                                            onTap: () => context
                                                .push(AppRoutesConst.search),
                                            child: const Padding(
                                                padding: EdgeInsets.all(18),
                                                child: Row(children: [
                                                  Icon(Icons.search_rounded,
                                                      color: AppTheme
                                                          .primaryColor),
                                                  SizedBox(width: 12),
                                                  Expanded(
                                                      child: Text(
                                                          'Search your next favourite',
                                                          style: TextStyle(
                                                              color: AppTheme
                                                                  .textSecondaryColor,
                                                              fontSize: 13))),
                                                  Icon(
                                                      Icons
                                                          .arrow_forward_rounded,
                                                      size: 20,
                                                      color: AppTheme
                                                          .primaryColor),
                                                ])))),
                                  ]))),
                      SliverToBoxAdapter(child: _banners()),
                      SliverToBoxAdapter(
                          child: ShopHeading(
                              title: 'Shop by category',
                              subtitle: 'A little something for everyone',
                              onAction: () =>
                                  context.push(AppRoutesConst.categories))),
                      SliverToBoxAdapter(child: _categories()),
                      SliverToBoxAdapter(child: _featured()),
                      SliverToBoxAdapter(
                          child: ShopHeading(
                              title: 'Picked for you',
                              subtitle: 'Explore the latest arrivals',
                              actionLabel: 'See more',
                              onAction: () =>
                                  context.go(AppRoutesConst.products))),
                      Consumer<ProductProvider>(
                          builder: (context, products, _) {
                        if (products.isLoading)
                          return const SliverToBoxAdapter(
                              child: Padding(
                                  padding: EdgeInsets.all(48),
                                  child: Center(
                                      child: CircularProgressIndicator())));
                        if (products.error != null)
                          return SliverToBoxAdapter(
                              child: ShopEmptyState(
                                  icon: Icons.wifi_off_rounded,
                                  title: 'Could not load products',
                                  message:
                                      'Please check your connection and try again.',
                                  onAction: _refresh));
                        if (products.products.isEmpty)
                          return const SliverToBoxAdapter(
                              child: ShopEmptyState(
                                  icon: Icons.shopping_bag_outlined,
                                  title: 'New finds are on their way',
                                  message:
                                      'Check back soon for the latest arrivals.'));
                        return SliverPadding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            sliver: SliverLayoutBuilder(
                                builder: (context, constraints) => SliverGrid(
                                      gridDelegate: shopGridDelegate(
                                          context, constraints.crossAxisExtent),
                                      delegate: SliverChildBuilderDelegate(
                                          (context, index) {
                                        final product =
                                            products.products[index];
                                        return ShopProductCard(
                                            product: product,
                                            onOpen: () => context.push(
                                                '/product/${Uri.encodeComponent(product.id)}'));
                                      },
                                          childCount:
                                              products.products.take(6).length),
                                    )));
                      }),
                      SliverToBoxAdapter(child:
                          Consumer<ReelProvider>(builder: (context, reels, _) {
                        if (reels.reels.isEmpty) return const SizedBox.shrink();
                        return Column(children: [
                          ShopHeading(
                              title: 'See it in action',
                              subtitle: 'A closer look at your next find',
                              onAction: () =>
                                  context.go(AppRoutesConst.reelsSection)),
                          SizedBox(
                              height: 215,
                              child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 20),
                                  itemCount: reels.reels.take(8).length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(width: 12),
                                  itemBuilder: (context, index) {
                                    final reel = reels.reels[index];
                                    return SizedBox(
                                        width: 146,
                                        child: Material(
                                            color: AppTheme.surfaceColor,
                                            borderRadius:
                                                BorderRadius.circular(22),
                                            clipBehavior: Clip.antiAlias,
                                            child: InkWell(
                                                onTap: () => context.go(
                                                    AppRoutesConst
                                                        .reelsSection),
                                                child: Stack(
                                                    fit: StackFit.expand,
                                                    children: [
                                                      if (reel.thumbnailUrl
                                                              ?.isNotEmpty ??
                                                          false)
                                                        ProductImageWidget(
                                                            imageUrl: reel
                                                                .thumbnailUrl!,
                                                            width: 146,
                                                            height: 215,
                                                            fit: BoxFit.cover),
                                                      const DecoratedBox(
                                                          decoration: BoxDecoration(
                                                              gradient: LinearGradient(
                                                                  begin: Alignment
                                                                      .topCenter,
                                                                  end: Alignment.bottomCenter,
                                                                  colors: [
                                                            Colors.transparent,
                                                            Colors.black87
                                                          ]))),
                                                      const Center(
                                                          child: Icon(
                                                              Icons
                                                                  .play_circle_fill_rounded,
                                                              size: 40,
                                                              color: AppTheme
                                                                  .secondaryColor)),
                                                      Positioned(
                                                          left: 12,
                                                          right: 12,
                                                          bottom: 16,
                                                          child: Text(
                                                              reel.title,
                                                              maxLines: 2,
                                                              overflow:
                                                                  TextOverflow
                                                                      .ellipsis,
                                                              style: const TextStyle(
                                                                  fontSize: 12,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w600))),
                                                    ]))));
                                  })),
                        ]);
                      })),
                      const SliverToBoxAdapter(
                          child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 32),
                              child: Column(children: [
                                Icon(Icons.auto_awesome_outlined,
                                    color: AppTheme.primaryColor, size: 20),
                                SizedBox(height: 8),
                                Text('A little more value. Every day.',
                                    style: TextStyle(
                                        color: AppTheme.textSecondaryColor,
                                        fontSize: 12)),
                              ]))),
                    ],
                  )),
            ))),
        bottomNavigationBar: const AppBottomNav(currentIndex: 0),
      );

  Widget _featured() => Consumer<ProductProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading || provider.products.isEmpty) {
            return const SizedBox.shrink();
          }
          final items = provider.products.take(5).toList(growable: false);
          final cardWidth = math.min(
              420.0, math.max(270.0, MediaQuery.sizeOf(context).width - 40));
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShopHeading(
                title: 'Featured finds',
                subtitle: 'Standout pieces, picked for you',
                onAction: () => context.go(AppRoutesConst.products),
              ),
              SizedBox(
                height: 246,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 14),
                  itemBuilder: (context, index) {
                    final product = items[index];
                    return SizedBox(
                      width: cardWidth,
                      child: _FeaturedProductCard(
                        product: product,
                        width: cardWidth,
                        onTap: () => context.push(
                            '/product/${Uri.encodeComponent(product.id)}'),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      );

  Widget _banners() =>
      Consumer<BannerProvider>(builder: (context, provider, _) {
        if (provider.banners.isEmpty)
          return Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: ShopPanel(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    const Row(children: [
                      Icon(Icons.auto_awesome,
                          color: AppTheme.primaryColor, size: 18),
                      SizedBox(width: 8),
                      Expanded(
                          child: Text('MAKE ROOM FOR SOMETHING NEW',
                              style: TextStyle(
                                  color: AppTheme.secondaryColor,
                                  fontSize: 9,
                                  letterSpacing: 1)))
                    ]),
                    const SizedBox(height: 16),
                    const Text('Your everyday upgrade.',
                        style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -.7)),
                    const SizedBox(height: 8),
                    const Text('Explore our collection at your own pace.',
                        style: TextStyle(
                            color: AppTheme.textSecondaryColor, fontSize: 12)),
                    const SizedBox(height: 18),
                    FilledButton(
                        onPressed: () => context.go(AppRoutesConst.products),
                        child: const Text('Explore the shop')),
                  ])));
        return Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
            child: Column(children: [
              SizedBox(
                  height: 210,
                  child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: PageView.builder(
                          controller: _bannerController,
                          itemCount: provider.banners.length,
                          onPageChanged: (value) =>
                              setState(() => _bannerIndex = value),
                          itemBuilder: (context, index) {
                            final banner = provider.banners[index];
                            return Stack(fit: StackFit.expand, children: [
                              ProductImageWidget(
                                  imageUrl: banner.imageURL,
                                  width: math.min(
                                      MediaQuery.sizeOf(context).width, 1200.0),
                                  height: 210),
                              const DecoratedBox(
                                  decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                    Colors.transparent,
                                    Colors.black87
                                  ]))),
                              Positioned(
                                  left: 20,
                                  right: 20,
                                  bottom: 20,
                                  child: Text(banner.title,
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontSize: 24,
                                          fontWeight: FontWeight.w600))),
                            ]);
                          }))),
              const SizedBox(height: 12),
              Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                      provider.banners.length,
                      (index) => AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          height: 4,
                          width: index == _bannerIndex ? 24 : 6,
                          decoration: BoxDecoration(
                              color: index == _bannerIndex
                                  ? AppTheme.primaryColor
                                  : shopBorder,
                              borderRadius: BorderRadius.circular(4))))),
            ]));
      });

  Widget _categories() => Consumer2<CategoryProvider, ProductProvider>(
          builder: (context, provider, products, _) {
        final categories = provider.categoriesFor(
            products.products.map((product) => product.category));
        if (categories.isEmpty)
          return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: OutlinedButton(
                  onPressed: () => context.go(AppRoutesConst.products),
                  child: const Text('Browse all products')));
        return SizedBox(
            height: 88 + MediaQuery.textScalerOf(context).scale(11) * 2.8,
            child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: categories.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final category = categories[index];
                  return SizedBox(
                      width: 88,
                      child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () => context.go(Uri(
                                  path: AppRoutesConst.products,
                                  queryParameters: {'category': category})
                              .toString()),
                          child: Column(children: [
                            Container(
                                width: 68,
                                height: 64,
                                decoration: BoxDecoration(
                                    color: AppTheme.surfaceColor,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                        color: AppTheme.primaryColor
                                            .withValues(alpha: .22))),
                                child: Icon(_categoryIcon(category),
                                    color: AppTheme.primaryColor, size: 27)),
                            const SizedBox(height: 10),
                            Text(category,
                                maxLines: 2,
                                textAlign: TextAlign.center,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 11)),
                          ])));
                }));
      });

  IconData _categoryIcon(String category) {
    final name = category.toLowerCase();
    if (name.contains('cloth') || name.contains('fashion'))
      return Icons.checkroom_rounded;
    if (name.contains('elect')) return Icons.headphones_rounded;
    if (name.contains('beaut')) return Icons.spa_outlined;
    if (name.contains('home')) return Icons.chair_outlined;
    if (name.contains('sport')) return Icons.sports_basketball_outlined;
    if (name.contains('shoe')) return Icons.hiking_outlined;
    return Icons.category_outlined;
  }
}

class _FeaturedProductCard extends StatelessWidget {
  final ProductModel product;
  final double width;
  final VoidCallback onTap;

  const _FeaturedProductCard({
    required this.product,
    required this.width,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Material(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (product.images.isNotEmpty)
                ProductImageWidget(
                  imageUrl: product.images.first,
                  width: width,
                  height: 246,
                  fit: BoxFit.cover,
                )
              else
                const ColoredBox(color: AppTheme.cardColor),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0xE6000000)],
                    stops: [0.18, 1],
                  ),
                ),
              ),
              Positioned(
                top: 14,
                left: 14,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.auto_awesome_rounded,
                          size: 13, color: Colors.black),
                      SizedBox(width: 5),
                      Text('FEATURED',
                          style: TextStyle(
                              color: Colors.black,
                              fontSize: 9,
                              letterSpacing: 1.1,
                              fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 17,
                right: 16,
                bottom: 16,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(product.category.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: AppTheme.secondaryColor,
                                  fontSize: 9,
                                  letterSpacing: 1.4,
                                  fontWeight: FontWeight.w600)),
                          const SizedBox(height: 5),
                          Text(product.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  height: 1.15,
                                  fontWeight: FontWeight.w700)),
                          const SizedBox(height: 8),
                          Text(shopPrice(product.price),
                              style: const TextStyle(
                                  color: AppTheme.primaryColor,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    const CircleAvatar(
                      radius: 22,
                      backgroundColor: AppTheme.primaryColor,
                      child: Icon(Icons.arrow_forward_rounded,
                          color: Colors.black, size: 20),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}
