import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'dart:convert';
import 'dart:typed_data';
import '../services/image_storage_service.dart';
import '../theme/app_theme.dart';

Uint8List _decodeBase64ImageData(String imageData) {
  final base64Data = imageData.contains(',')
      ? imageData.substring(imageData.indexOf(',') + 1)
      : imageData;
  try {
    return base64Decode(base64Data);
  } catch (_) {
    return base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==');
  }
}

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
  Uint8List? _processedImageBytes;
  bool _isLoading = true;
  bool _hasError = false;
  int _requestGeneration = 0;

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
    final generation = ++_requestGeneration;
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      final input = widget.imageUrl;
      final isDirectImage = input.startsWith('http://') ||
          input.startsWith('https://') ||
          input.startsWith('data:image/');
      final processedUrl = isDirectImage
          ? input
          : await ImageStorageService.getImageWithFallback(input);
      final imageBytes = processedUrl.startsWith('data:image/')
          ? await compute(_decodeBase64ImageData, processedUrl)
          : null;
      if (mounted && generation == _requestGeneration) {
        setState(() {
          _processedImageUrl = processedUrl;
          _processedImageBytes = imageBytes;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error processing image: $e');
      if (mounted && generation == _requestGeneration) {
        setState(() {
          _hasError = true;
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _requestGeneration++;
    super.dispose();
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
        color: AppTheme.cardColor,
        borderRadius: widget.borderRadius,
      ),
      child: widget.placeholder ??
          const Center(
            child: Icon(Icons.image_outlined,
                color: AppTheme.primaryColor, size: 26),
          ),
    );
  }

  Widget _buildErrorWidget() {
    return Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: widget.borderRadius,
      ),
      child: widget.errorWidget ??
          const Center(
            child: Icon(
              Icons.image_not_supported,
              color: AppTheme.primaryColor,
              size: 34,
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
            _processedImageBytes ?? Uint8List(0),
            width: widget.width,
            height: widget.height,
            cacheWidth: _cacheDimension(widget.width),
            cacheHeight: _cacheDimension(widget.height),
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
            memCacheWidth: _cacheDimension(widget.width),
            memCacheHeight: _cacheDimension(widget.height),
          ),
        ),
      );
    } else {
      // Fallback for unknown URL types
      return _buildErrorWidget();
    }
  }

  int? _cacheDimension(double? logicalDimension) {
    if (logicalDimension == null || !logicalDimension.isFinite) return null;
    return (logicalDimension * MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(1, 4096)
        .toInt();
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
