import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers/product_provider.dart';
import '../../core/routes/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/shop_widgets.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  String _query = '';
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ProductProvider>().ensureLoaded();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            title: const Text('Find something good'),
            centerTitle: false,
            leading: IconButton(
                tooltip: 'Back',
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => context.canPop()
                    ? context.pop()
                    : context.go(AppRoutesConst.home))),
        body: SafeArea(
            top: false,
            child: Center(
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1200),
                    child: Consumer<ProductProvider>(
                        builder: (context, provider, _) {
                      final query = _query.trim().toLowerCase();
                      final products = provider.products
                          .where((p) =>
                              '${p.title} ${p.category} ${p.description}'
                                  .toLowerCase()
                                  .contains(query))
                          .toList();
                      return CustomScrollView(
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          slivers: [
                            SliverToBoxAdapter(
                                child: Padding(
                                    padding: const EdgeInsets.all(20),
                                    child: TextField(
                                      controller: _controller,
                                      autofocus: true,
                                      textInputAction: TextInputAction.search,
                                      onChanged: (value) =>
                                          setState(() => _query = value),
                                      onTapOutside: (_) => FocusManager
                                          .instance.primaryFocus
                                          ?.unfocus(),
                                      decoration: InputDecoration(
                                          hintText:
                                              'Products, categories and more',
                                          prefixIcon: const Icon(
                                              Icons.search_rounded,
                                              color: AppTheme.primaryColor),
                                          suffixIcon: _query.isEmpty
                                              ? null
                                              : IconButton(
                                                  tooltip: 'Clear search',
                                                  icon: const Icon(
                                                      Icons.close_rounded),
                                                  onPressed: () {
                                                    _controller.clear();
                                                    setState(() => _query = '');
                                                  })),
                                    ))),
                            if (provider.isLoading)
                              const SliverFillRemaining(
                                  child: Center(
                                      child: CircularProgressIndicator()))
                            else if (provider.error != null)
                              SliverFillRemaining(
                                  child: ShopEmptyState(
                                      icon: Icons.wifi_off_rounded,
                                      title: 'Could not load the shop',
                                      message:
                                          'Check your connection and try again.',
                                      onAction: () => provider.loadProducts()))
                            else if (query.isEmpty)
                              const SliverFillRemaining(
                                  child: ShopEmptyState(
                                      icon: Icons.search_rounded,
                                      title: 'What’s on your wish list?',
                                      message:
                                          'Search by product, category or a little inspiration.'))
                            else if (products.isEmpty)
                              const SliverFillRemaining(
                                  child: ShopEmptyState(
                                      icon: Icons.search_off_rounded,
                                      title: 'No matches just yet',
                                      message:
                                          'Try a different word or a broader search.'))
                            else ...[
                              SliverToBoxAdapter(
                                  child: Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                          20, 0, 20, 16),
                                      child: Text(
                                          '${products.length} finds for “${_query.trim()}”',
                                          style: const TextStyle(
                                              color:
                                                  AppTheme.textSecondaryColor,
                                              fontSize: 12)))),
                              SliverPadding(
                                  padding:
                                      const EdgeInsets.fromLTRB(20, 0, 20, 24),
                                  sliver: SliverLayoutBuilder(
                                      builder: (context, constraints) =>
                                          SliverGrid(
                                            gridDelegate: shopGridDelegate(
                                                context,
                                                constraints.crossAxisExtent),
                                            delegate: SliverChildBuilderDelegate(
                                                (context, index) => ShopProductCard(
                                                    product: products[index],
                                                    onOpen: () => context.push(
                                                        '/product/${Uri.encodeComponent(products[index].id)}')),
                                                childCount: products.length),
                                          ))),
                            ],
                          ]);
                    })))),
      );
}
