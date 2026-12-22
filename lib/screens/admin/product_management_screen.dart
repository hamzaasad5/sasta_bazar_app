import '../../core/routes/app_navigation.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/routes/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/providers/product_provider.dart';
import '../../core/providers/category_provider.dart';
import '../../core/models/product_model.dart';
import '../../core/utils/image_utils.dart';
import '../../core/services/image_storage_service.dart';
import '../../core/widgets/product_image_widget.dart';

class ProductManagementScreen extends StatefulWidget {
  const ProductManagementScreen({super.key});

  @override
  State<ProductManagementScreen> createState() =>
      _ProductManagementScreenState();
}

class _ProductManagementScreenState extends State<ProductManagementScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _stockController = TextEditingController();
  final _categoryController = TextEditingController();
  final _sizeController = TextEditingController();
  final _sizesInputController = TextEditingController();
  List<String> _selectedSizes = [];

  List<String> _selectedImages = [];
  bool _isLoading = false;
  bool _isAddingProduct = false;
  ProductModel? _editingProduct;
  VoidCallback? _editorRefresh;

  void _refreshEditor([VoidCallback? update]) {
    update?.call();
    final refreshEditor = _editorRefresh;
    if (refreshEditor != null) {
      refreshEditor();
    } else if (mounted) {
      setState(() {});
    }
  }

  // Remove hardcoded categories list - we'll use the dynamic list from CategoryProvider instead

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ProductProvider>().ensureLoaded(adminView: true);
      context.read<CategoryProvider>().ensureLoaded();
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _categoryController.dispose();
    _sizeController.dispose();
    _sizesInputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppTheme.backgroundColor,
        elevation: 0,
        title: const Text(
          'Product Management',
          style: TextStyle(color: Colors.white),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => AppNavigation.back(context,
              fallback: AppRoutesConst.adminDashboard),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: Colors.white),
            onPressed: () => _showAddProductDialog(),
          ),
        ],
      ),
      body: Consumer<ProductProvider>(
        builder: (context, productProvider, child) {
          if (productProvider.isLoading) {
            return const Center(
              child: CircularProgressIndicator(color: AppTheme.primaryColor),
            );
          }

          if (productProvider.error != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.error,
                    size: 80,
                    color: Colors.red,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Error loading products',
                    style: const TextStyle(color: Colors.red, fontSize: 18),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    productProvider.error!,
                    style: const TextStyle(color: Colors.grey, fontSize: 14),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      productProvider.clearError();
                      productProvider.loadProducts(adminView: true);
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          if (productProvider.products.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.inventory_2,
                    size: 80,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'No products available',
                    style: TextStyle(color: Colors.grey, fontSize: 18),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Add your first product to get started',
                    style: TextStyle(color: Colors.grey, fontSize: 14),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: productProvider.products.length,
            itemBuilder: (context, index) {
              final product = productProvider.products[index];
              return _buildProductCard(product);
            },
          );
        },
      ),
    );
  }

  Widget _buildProductCard(ProductModel product) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          // Product Image
          Container(
            height: 200,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(12)),
              color: Colors.grey[900],
            ),
            child: product.images.isNotEmpty
                ? ClipRRect(
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(12)),
                    child: ProductImageWidget(
                      imageUrl: product.images.first,
                      width: double.infinity,
                      height: 200,
                      fit: BoxFit.cover,
                      errorWidget: Container(
                        color: Colors.grey[900],
                        child: const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.image,
                                color: Colors.grey,
                                size: 48,
                              ),
                              SizedBox(height: 8),
                              Text(
                                'Image not available',
                                style: TextStyle(color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  )
                : Container(
                    color: Colors.grey[900],
                    child: const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.image,
                            color: Colors.grey,
                            size: 48,
                          ),
                          SizedBox(height: 8),
                          Text(
                            'No image',
                            style: TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),

          // Product Info
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        product.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: product.isAvailable
                            ? Colors.green.withValues(alpha: 0.2)
                            : Colors.red.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        product.isAvailable ? 'Available' : 'Unavailable',
                        style: TextStyle(
                          color:
                              product.isAvailable ? Colors.green : Colors.red,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  product.description,
                  style: const TextStyle(color: Colors.grey),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(
                      '₨${product.price.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: AppTheme.primaryColor,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.grey[700],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Sizes: ${product.availableSizes.join(', ')}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Stock: ${product.stockQuantity}',
                      style: const TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _showEditProductDialog(product),
                        icon: const Icon(Icons.edit, size: 16),
                        label: const Text('Edit'),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppTheme.primaryColor),
                          foregroundColor: AppTheme.primaryColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => _toggleProductAvailability(product),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: product.isAvailable
                              ? Colors.orange
                              : Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              product.isAvailable
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                              size: 14,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                product.isAvailable ? 'Hide' : 'Show',
                                style: const TextStyle(fontSize: 12),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => _deleteProduct(product),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.delete, size: 14),
                            const SizedBox(width: 4),
                            const Flexible(
                              child: Text(
                                'Delete',
                                style: TextStyle(fontSize: 12),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showAddProductDialog() {
    _resetForm();
    _isAddingProduct = true;
    _showProductDialog();
  }

  void _showEditProductDialog(ProductModel product) {
    _editingProduct = product;
    _isAddingProduct = false;

    _titleController.text = product.title;
    _descriptionController.text = product.description;
    _priceController.text = product.price.toString();
    _stockController.text = product.stockQuantity.toString();
    _categoryController.text = product.category;
    _sizeController.text = product.size;
    _selectedSizes = List<String>.from(product.availableSizes);
    _sizesInputController.text = _selectedSizes.join(', ');

    // Filter out blob URLs when editing, but keep data URLs and other valid URLs
    _selectedImages =
        product.images.where((url) => !url.startsWith('blob:')).toList();

    // If no valid images, add a placeholder
    if (_selectedImages.isEmpty) {
      _selectedImages = ImageUtils.getPlaceholderImages(1);
    }

    print('Editing product with images: ${product.images}');
    print('Selected images: $_selectedImages');
    print('Selected sizes: $_selectedSizes');

    _showProductDialog();
  }

  void _showProductDialog() {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => _ProductEditorPage(owner: this),
      fullscreenDialog: true,
    ));
  }

  Widget _buildImagesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Product Images',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.grey[800],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${_selectedImages.length} selected',
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Tip: Tap + to add more. Tap × on a thumbnail to remove.',
                style: TextStyle(color: Colors.grey, fontSize: 12),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          height: 140,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: _selectedImages.length + 1,
            itemBuilder: (context, index) {
              if (index == _selectedImages.length) {
                return _buildAddImageButton();
              }
              return _buildImageItem(index);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildAddImageButton() {
    return Container(
      width: 120,
      height: 120,
      margin: const EdgeInsets.only(right: 8),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey),
      ),
      child: IconButton(
        icon: const Icon(Icons.add, color: Colors.grey),
        onPressed: _pickImage,
      ),
    );
  }

  Widget _buildImageItem(int index) {
    final label = _getImageLabel(_selectedImages[index]);
    return Container(
      width: 120,
      margin: const EdgeInsets.only(right: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 120,
            height: 100,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey),
            ),
            child: Stack(
              children: [
                ProductImageWidget(
                  imageUrl: _selectedImages[index],
                  width: 120,
                  height: 100,
                  fit: BoxFit.cover,
                  borderRadius: BorderRadius.circular(8),
                  placeholder: Container(
                    width: 120,
                    height: 100,
                    color: Colors.grey[900],
                    child: const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                  ),
                  errorWidget: Container(
                    width: 120,
                    height: 100,
                    color: Colors.grey[900],
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.image, color: Colors.grey, size: 24),
                        SizedBox(height: 4),
                        Text(
                          'Error',
                          style: TextStyle(color: Colors.grey, fontSize: 10),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: 4,
                  bottom: 4,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.6),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '#${index + 1}',
                      style: const TextStyle(color: Colors.white, fontSize: 10),
                    ),
                  ),
                ),
                Positioned(
                  top: 4,
                  right: 4,
                  child: GestureDetector(
                    onTap: () => _removeImage(index),
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.close,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white, fontSize: 12),
          ),
        ],
      ),
    );
  }

  String _getImageLabel(String source) {
    // If it's a Hive key produced by processAndStoreImage: "timestamp_filename"
    if (!source.startsWith('http') && !source.startsWith('data:')) {
      final parts = source.split('_');
      if (parts.length > 1) {
        return parts.sublist(1).join('_');
      }
      return source;
    }
    // If it's a URL, show last path segment
    if (source.startsWith('http')) {
      try {
        final uri = Uri.parse(source);
        final seg =
            uri.pathSegments.isNotEmpty ? uri.pathSegments.last : source;
        return seg;
      } catch (_) {
        return 'image';
      }
    }
    // Data URL fallback
    return 'image';
  }

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    List<XFile> files = [];
    try {
      // Try multi-select where supported
      final multi = await picker.pickMultiImage();
      if (multi.isNotEmpty) {
        files = multi;
      } else {
        final single = await picker.pickImage(source: ImageSource.gallery);
        if (single != null) files = [single];
      }
    } catch (_) {
      final single = await picker.pickImage(source: ImageSource.gallery);
      if (single != null) files = [single];
    }

    if (!mounted || files.isEmpty) return;

    _refreshEditor(() {
      _isLoading = true;
    });

    var addedCount = 0;
    for (final image in files) {
      try {
        print('Processing image: ${image.name}');
        // Process image and store (returns data URL). This ensures immediate runtime preview works.
        final imageDataUrl =
            await ImageStorageService.processAndStoreImage(image);
        if (!mounted) return;
        _refreshEditor(() {
          _selectedImages.add(imageDataUrl);
          addedCount++;
        });
      } catch (e) {
        print('Error processing image: $e');
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Some images failed to process: ${e.toString()}'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }

    if (!mounted) return;
    _refreshEditor(() {
      _isLoading = false;
    });

    if (addedCount == 0) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$addedCount image${addedCount > 1 ? 's' : ''} added'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _removeImage(int index) {
    _refreshEditor(() {
      _selectedImages.removeAt(index);
    });
  }

  Future<void> _saveProduct() async {
    if (_isLoading || !(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    if (_selectedImages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add at least one product image'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final price = double.tryParse(_priceController.text.trim());
    final stock = int.tryParse(_stockController.text.trim());
    if (price == null ||
        !price.isFinite ||
        price <= 0 ||
        stock == null ||
        stock < 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text(
            'Enter a valid price and a non-negative whole stock quantity.'),
      ));
      return;
    }
    // Check if at least one size is selected
    if (_selectedSizes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one size'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    _refreshEditor(() {
      _isLoading = true;
    });

    try {
      // Use the selected images directly - they are now base64 data URLs stored in Hive
      List<String> imagesToSave = _selectedImages;

      if (imagesToSave.fold<int>(
              0, (size, image) => size + utf8.encode(image).length) >
          800000) {
        throw StateError(
            'Selected images are too large to save together. Please use smaller images.');
      }

      if (imagesToSave.isEmpty) {
        imagesToSave = ImageUtils.getPlaceholderImages(1);
      }

      print('Saving product with ${imagesToSave.length} images');
      for (int i = 0; i < imagesToSave.length; i++) {
        print(
            'Image $i: ${imagesToSave[i].substring(0, imagesToSave[i].length.clamp(0, 50))}...'); // Show first 50 chars
      }

      final product = ProductModel(
        id: _editingProduct?.id ?? '',
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        price: price,
        images: imagesToSave,
        category: _categoryController.text,
        size: _selectedSizes.isNotEmpty ? _selectedSizes.first : 'M',
        availableSizes: _selectedSizes,
        isAvailable: true,
        stockQuantity: stock,
        rating: _editingProduct?.rating ?? 0.0,
        reviewCount: _editingProduct?.reviewCount ?? 0,
        createdAt: _editingProduct?.createdAt ?? DateTime.now(),
        updatedAt: DateTime.now(),
      );

      bool success;
      if (_isAddingProduct) {
        success = await context.read<ProductProvider>().addProduct(product);
      } else {
        success = await context.read<ProductProvider>().updateProduct(product);
      }

      if (!mounted) return;
      if (success) {
        Navigator.pop(context);
        // Reload products to show the updated list
        context.read<ProductProvider>().loadProducts(adminView: true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isAddingProduct
                ? 'Product added successfully!'
                : 'Product updated successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to save product'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted)
        _refreshEditor(() {
          _isLoading = false;
        });
    }
  }

  void _resetForm() {
    _titleController.clear();
    _descriptionController.clear();
    _priceController.clear();
    _stockController.clear();
    _categoryController.clear();
    _sizeController.clear();
    _sizesInputController.clear();
    _selectedImages.clear();
    _selectedSizes = [];
    _editingProduct = null;
  }

  void _toggleProductAvailability(ProductModel product) {
    final updatedProduct = ProductModel(
      id: product.id,
      title: product.title,
      description: product.description,
      price: product.price,
      images: product.images,
      category: product.category,
      size: product.size,
      availableSizes: product.availableSizes,
      isAvailable: !product.isAvailable,
      stockQuantity: product.stockQuantity,
      rating: product.rating,
      reviewCount: product.reviewCount,
      createdAt: product.createdAt,
      updatedAt: DateTime.now(),
    );

    context.read<ProductProvider>().updateProduct(updatedProduct);
  }

  void _deleteProduct(ProductModel product) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        backgroundColor: AppTheme.surfaceColor,
        title: const Text(
          'Delete Product',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'Are you sure you want to delete "${product.title}"?',
          style: const TextStyle(color: Colors.grey),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final success = await context
                  .read<ProductProvider>()
                  .deleteProduct(product.id);
              if (!mounted) return;
              if (success) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Product deleted successfully!'),
                    backgroundColor: Colors.green,
                  ),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Failed to delete product'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

class _ProductEditorPage extends StatefulWidget {
  final _ProductManagementScreenState owner;
  const _ProductEditorPage({required this.owner});

  @override
  State<_ProductEditorPage> createState() => _ProductEditorPageState();
}

class _ProductEditorPageState extends State<_ProductEditorPage> {
  _ProductManagementScreenState get owner => widget.owner;

  @override
  void initState() {
    super.initState();
    owner._editorRefresh = () {
      if (mounted) setState(() {});
    };
  }

  @override
  void dispose() {
    owner._editorRefresh = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categories = owner.context.read<CategoryProvider>().categories;
    return PopScope(
      canPop: !owner._isLoading,
      child: Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        appBar: AppBar(
          backgroundColor: AppTheme.backgroundColor,
          title: Text(owner._isAddingProduct ? 'Add product' : 'Edit product'),
          leading: IconButton(
            tooltip: 'Back',
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back_rounded),
          ),
        ),
        body: SafeArea(
          top: false,
          child: Form(
            key: owner._formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.cardColor,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Product photos',
                          style: TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 12),
                      owner._buildImagesSection(),
                      if (owner._isLoading) ...[
                        const SizedBox(height: 12),
                        const LinearProgressIndicator(
                            color: AppTheme.primaryColor),
                        const SizedBox(height: 6),
                        const Text('Preparing images…',
                            style: TextStyle(color: Colors.white70)),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const Text('Product details',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                TextFormField(
                  controller: owner._titleController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                      labelText: 'Product title',
                      prefixIcon: Icon(Icons.title_rounded)),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Enter a product title'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: owner._descriptionController,
                  textCapitalization: TextCapitalization.sentences,
                  maxLines: 3,
                  decoration: const InputDecoration(
                      labelText: 'Description',
                      prefixIcon: Icon(Icons.notes_rounded),
                      alignLabelWithHint: true),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Enter a description'
                      : null,
                ),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                      child: TextFormField(
                    controller: owner._priceController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                        labelText: 'Price (PKR)',
                        prefixIcon: Icon(Icons.currency_rupee_rounded)),
                    validator: (v) => double.tryParse((v ?? '').trim()) == null
                        ? 'Enter a valid price'
                        : null,
                  )),
                  const SizedBox(width: 12),
                  Expanded(
                      child: TextFormField(
                    controller: owner._stockController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'Stock',
                        prefixIcon: Icon(Icons.inventory_2_outlined)),
                    validator: (v) => int.tryParse((v ?? '').trim()) == null
                        ? 'Enter valid stock'
                        : null,
                  )),
                ]),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue:
                      categories.contains(owner._categoryController.text)
                          ? owner._categoryController.text
                          : null,
                  dropdownColor: AppTheme.surfaceColor,
                  decoration: const InputDecoration(
                      labelText: 'Category',
                      prefixIcon: Icon(Icons.category_outlined)),
                  items: categories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) owner._categoryController.text = v;
                  },
                  validator: (v) =>
                      v == null || v.isEmpty ? 'Choose a category' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: owner._sizesInputController,
                  decoration: const InputDecoration(
                      labelText: 'Available sizes',
                      hintText: 'For example: S, M, L or 30, 32, 34',
                      prefixIcon: Icon(Icons.straighten_rounded)),
                  onChanged: (value) {
                    owner._refreshEditor(() {
                      owner._selectedSizes = value
                          .split(RegExp(r'[,;]'))
                          .map((s) => s.trim())
                          .where((s) => s.isNotEmpty)
                          .toSet()
                          .toList();
                    });
                  },
                  validator: (v) => (v ?? '')
                          .split(RegExp(r'[,;]'))
                          .where((s) => s.trim().isNotEmpty)
                          .isEmpty
                      ? 'Enter at least one size'
                      : null,
                ),
                if (owner._selectedSizes.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text('Sizes: ${owner._selectedSizes.join(', ')}',
                      style: const TextStyle(color: AppTheme.primaryColor)),
                ],
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: FilledButton.icon(
              onPressed: owner._isLoading ? null : owner._saveProduct,
              icon: owner._isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : Icon(owner._isAddingProduct
                      ? Icons.add_rounded
                      : Icons.save_rounded),
              label: Text(owner._isLoading
                  ? 'Please wait…'
                  : owner._isAddingProduct
                      ? 'Add product'
                      : 'Save changes'),
            ),
          ),
        ),
      ),
    );
  }
}
