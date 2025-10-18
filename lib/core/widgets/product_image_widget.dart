import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'dart:convert';
import 'dart:typed_data';
import '../services/image_storage_service.dart';

class ProductImageWidget extends StatefulWidget {
  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final Widget? placeholder;
  final Widget? errorWidget;
  final Color? backgroundColor;

  const ProductImageWidget({
    Key? key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.placeholder,
    this.errorWidget,
    this.backgroundColor,
  }) : super(key: key);

  @override
  State<ProductImageWidget> createState() => _ProductImageWidgetState();
}

class _ProductImageWidgetState extends State<ProductImageWidget> {
  String? _processedImageUrl;
  bool _isLoading = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _processImage();
  }

  @override
  void didUpdateWidget(ProductImageWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl) {
      _processImage();
    }
  }

  Future<void> _processImage() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      final processedUrl =
          await ImageStorageService.getImageWithFallback(widget.imageUrl);
      if (mounted) {
        setState(() {
          _processedImageUrl = processedUrl;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error processing image: $e');
      if (mounted) {
        setState(() {
          _hasError = true;
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return _buildLoadingWidget();
    }

    if (_hasError || _processedImageUrl == null) {
      return _buildErrorWidget();
    }

    return _buildImageWidget();
  }

  Widget _buildLoadingWidget() {
    return Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: widget.borderRadius,
      ),
      child: widget.placeholder ??
          const Center(
            child: CircularProgressIndicator(),
          ),
    );
  }

  Widget _buildErrorWidget() {
    return Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: widget.borderRadius,
      ),
      child: widget.errorWidget ??
          const Center(
            child: Icon(
              Icons.image_not_supported,
              color: Colors.grey,
              size: 48,
            ),
          ),
    );
  }

  Widget _buildImageWidget() {
    final imageUrl = _processedImageUrl!;

    // Handle different types of image URLs
    if (imageUrl.startsWith('data:image/')) {
      // Data URL (base64)
      return Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: widget.backgroundColor,
          borderRadius: widget.borderRadius,
        ),
        child: ClipRRect(
          borderRadius: widget.borderRadius ?? BorderRadius.zero,
          child: Image.memory(
            _decodeBase64Image(imageUrl),
            width: widget.width,
            height: widget.height,
            fit: widget.fit,
            errorBuilder: (context, error, stackTrace) {
              return _buildErrorWidget();
            },
          ),
        ),
      );
    } else if (imageUrl.startsWith('https://') ||
        imageUrl.startsWith('http://')) {
      // Network URL (Firebase Storage or external)
      return Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: widget.backgroundColor,
          borderRadius: widget.borderRadius,
        ),
        child: ClipRRect(
          borderRadius: widget.borderRadius ?? BorderRadius.zero,
          child: CachedNetworkImage(
            imageUrl: imageUrl,
            width: widget.width,
            height: widget.height,
            fit: widget.fit,
            placeholder: (context, url) => _buildLoadingWidget(),
            errorWidget: (context, url, error) => _buildErrorWidget(),
            // Cache settings for better performance
            memCacheWidth: (widget.width != null && widget.width!.isFinite)
                ? widget.width!.toInt()
                : null,
            memCacheHeight: (widget.height != null && widget.height!.isFinite)
                ? widget.height!.toInt()
                : null,
          ),
        ),
      );
    } else {
      // Fallback for unknown URL types
      return _buildErrorWidget();
    }
  }

  Uint8List _decodeBase64Image(String base64String) {
    try {
      // Remove data URL prefix if present
      final base64Data = base64String.contains(',')
          ? base64String.split(',')[1]
          : base64String;

      return base64Decode(base64Data);
    } catch (e) {
      print('Error decoding base64 image: $e');
      // Return a minimal 1x1 transparent pixel
      return base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==');
    }
  }
}

// Helper widget for displaying multiple product images
class ProductImagesWidget extends StatelessWidget {
  final List<String> imageUrls;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final bool showPageIndicator;
  final PageController? pageController;

  const ProductImagesWidget({
    Key? key,
    required this.imageUrls,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.showPageIndicator = false,
    this.pageController,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (imageUrls.isEmpty) {
      return Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: Colors.grey[300],
          borderRadius: borderRadius,
        ),
        child: const Center(
          child: Icon(
            Icons.image_not_supported,
            color: Colors.grey,
            size: 48,
          ),
        ),
      );
    }

    if (imageUrls.length == 1) {
      return ProductImageWidget(
        imageUrl: imageUrls.first,
        width: width,
        height: height,
        fit: fit,
        borderRadius: borderRadius,
      );
    }

    return Stack(
      children: [
        PageView.builder(
          controller: pageController,
          itemCount: imageUrls.length,
          itemBuilder: (context, index) {
            return ProductImageWidget(
              imageUrl: imageUrls[index],
              width: width,
              height: height,
              fit: fit,
              borderRadius: borderRadius,
            );
          },
        ),
        if (showPageIndicator && imageUrls.length > 1)
          Positioned(
            bottom: 8,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                imageUrls.length,
                (index) => Container(
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.7),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
