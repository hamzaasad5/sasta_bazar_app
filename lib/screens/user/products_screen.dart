import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/product_model.dart';
import '../../core/providers/product_provider.dart';
import '../../core/providers/category_provider.dart';
import '../../core/routes/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/cart_icon_button.dart';
import '../../core/widgets/app_bottom_nav.dart';
import '../../core/widgets/shop_widgets.dart';

class ProductsScreen extends StatefulWidget {
  final String? initialCategory;
  const ProductsScreen({super.key, this.initialCategory});
  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  static const int _pageSize = 12;
  late String _category;
  String _sort = 'Newest';
  int _currentPage = 0;
  @override
  void initState() {
    super.initState();
    _category = widget.initialCategory ?? 'All';
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ProductProvider>().ensureLoaded();
      context.read<CategoryProvider>().ensureLoaded();
    });
  }

  @override
  void didUpdateWidget(covariant ProductsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialCategory != widget.initialCategory) {
      _category = widget.initialCategory ?? 'All';
      _currentPage = 0;
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            title: const Text('The collection'),
            centerTitle: false,
            automaticallyImplyLeading: false,
            actions: [
              IconButton(
                  tooltip: 'Search',
                  icon: const Icon(Icons.search_rounded),
                  onPressed: () => context.push(AppRoutesConst.search)),
              CartIconButton(onPressed: () => context.go(AppRoutesConst.cart)),
              const SizedBox(width: 8)
            ]),
        body: SafeArea(
            top: false,
            bottom: false,
            child: Center(
                child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: Consumer2<ProductProvider, CategoryProvider>(
                  builder: (context, provider, categoryProvider, _) {
                final categories = [
                  'All',
                  ...categoryProvider.categoriesFor(
                    provider.products.map((product) => product.category),
                  ),
                ];
                if (_category.toLowerCase() != 'all' &&
                    !categories.any((c) =>
                        c.toLowerCase() == _category.toLowerCase())) {
                  categories.add(_category);
                }
                final products = provider.products
                    .where((p) =>
                        _category == 'All' ||
                        p.category.toLowerCase() == _category.toLowerCase())
                    .toList();
                if (_sort == 'Price: low to high')
                  products.sort((a, b) => a.price.compareTo(b.price));
                if (_sort == 'Price: high to low')
                  products.sort((a, b) => b.price.compareTo(a.price));
                if (_sort == 'Top rated')
                  products.sort((a, b) => b.rating.compareTo(a.rating));
                final pageCount = (products.length / _pageSize).ceil();
                final page = pageCount == 0
                    ? 0
                    : _currentPage.clamp(0, pageCount - 1).toInt();
                final pageProducts = products
                    .skip(page * _pageSize)
                    .take(_pageSize)
                    .toList(growable: false);
                return RefreshIndicator(
                    onRefresh: () => provider.loadProducts(),
                    child: CustomScrollView(
                      physics: const BouncingScrollPhysics(
                          parent: AlwaysScrollableScrollPhysics()),
                      cacheExtent: 480,
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      slivers: [
                        const SliverToBoxAdapter(
                            child: Padding(
                                padding: EdgeInsets.fromLTRB(20, 20, 20, 6),
                                child: Text('Find your next favourite.',
                                    style: TextStyle(
                                        fontSize: 28,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: -1)))),
                        const SliverToBoxAdapter(
                            child: Padding(
                                padding: EdgeInsets.symmetric(horizontal: 20),
                                child: Text(
                                    'Thoughtful finds. Everyday prices.',
                                    style: TextStyle(
                                        color: AppTheme.textSecondaryColor,
                                        fontSize: 13)))),
                        SliverToBoxAdapter(
                            child: Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(20, 20, 20, 8),
                                child: SizedBox(
                                  height: 42,
                                  child: ListView.separated(
                                    scrollDirection: Axis.horizontal,
                                    physics: const BouncingScrollPhysics(),
                                    itemCount: categories.length,
                                    separatorBuilder: (_, __) =>
                                        const SizedBox(width: 8),
                                    itemBuilder: (context, index) {
                                      final category = categories[index];
                                      return ChoiceChip(
                                        label: Text(category),
                                        selected: category.toLowerCase() ==
                                            _category.toLowerCase(),
                                        showCheckmark: false,
                                        onSelected: (_) => setState(() {
                                          _category = category;
                                          _currentPage = 0;
                                        }),
                                      );
                                    },
                                  ),
                                ))),
                        SliverToBoxAdapter(
                            child: Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(20, 4, 12, 12),
                                child: Row(children: [
                                  Expanded(
                                      child: Text('${products.length} finds',
                                          style: const TextStyle(
                                              color:
                                                  AppTheme.textSecondaryColor,
                                              fontSize: 12))),
                                  PopupMenuButton<String>(
                                      tooltip: 'Sort products',
                                      initialValue: _sort,
                                      onSelected: (value) => setState(() {
                                            _sort = value;
                                            _currentPage = 0;
                                          }),
                                      itemBuilder: (_) => [
                                            'Newest',
                                            'Price: low to high',
                                            'Price: high to low',
                                            'Top rated'
                                          ]
                                              .map((value) => PopupMenuItem(
                                                  value: value,
                                                  child: Text(value)))
                                              .toList(),
                                      child: Padding(
                                          padding: const EdgeInsets.all(12),
                                          child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(Icons.sort_rounded,
                                                    color:
                                                        AppTheme.primaryColor,
                                                    size: 18),
                                                const SizedBox(width: 6),
                                                Text(_sort,
                                                    style: const TextStyle(
                                                        fontSize: 12))
                                              ]))),
                                ]))),
                        if (provider.isLoading)
                          const SliverFillRemaining(
                              child: Center(child: CircularProgressIndicator()))
                        else if (provider.error != null)
                          SliverFillRemaining(
                              child: ShopEmptyState(
                                  icon: Icons.wifi_off_rounded,
                                  title: 'Let’s try that again',
                                  message: provider.error!,
                                  onAction: () => provider.loadProducts()))
                        else if (products.isEmpty)
                          SliverFillRemaining(
                              child: ShopEmptyState(
                                  icon: Icons.search_off_rounded,
                                  title: 'No finds here yet',
                                  message:
                                      'Try another category or explore the whole collection.',
                                  actionLabel: 'Show all products',
                                  onAction: () => setState(() {
                                        _category = 'All';
                                        _currentPage = 0;
                                      })))
                        else
                          _grid(pageProducts),
                        if (!provider.isLoading &&
                            provider.error == null &&
                            products.isNotEmpty &&
                            pageCount > 1)
                          SliverToBoxAdapter(
                              child: _pagination(page, pageCount)),
                        const SliverToBoxAdapter(child: SizedBox(height: 28)),
                      ],
                    ));
              }),
            ))),
        bottomNavigationBar: const AppBottomNav(currentIndex: 1),
      );
  Widget _grid(List<ProductModel> products) => SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      sliver: SliverLayoutBuilder(
          builder: (context, constraints) => SliverGrid(
                gridDelegate:
                    shopGridDelegate(context, constraints.crossAxisExtent),
                delegate: SliverChildBuilderDelegate(
                    (context, index) => ShopProductCard(
                        product: products[index],
                        onOpen: () => context.push(
                            '/product/${Uri.encodeComponent(products[index].id)}')),
                    childCount: products.length),
              )));

  Widget _pagination(int page, int pageCount) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton.filledTonal(
              tooltip: 'Previous page',
              onPressed: page > 0
                  ? () => setState(() => _currentPage = page - 1)
                  : null,
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            const SizedBox(width: 16),
            Text(
              'Page ${page + 1} of $pageCount',
              style: const TextStyle(
                color: AppTheme.textSecondaryColor,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 16),
            IconButton.filledTonal(
              tooltip: 'Next page',
              onPressed: page + 1 < pageCount
                  ? () => setState(() => _currentPage = page + 1)
                  : null,
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
      );
}
