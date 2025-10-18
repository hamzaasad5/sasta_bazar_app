import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/image_utils.dart';
import '../services/image_storage_service.dart';

class ProductModel {
  final String id;
  final String title;
  final String description;
  final double price;
  final List<String> images;
  final String category;
  final String size;
  final List<String> availableSizes;
  final bool isAvailable;
  final int stockQuantity;
  final double rating;
  final int reviewCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  ProductModel({
    required this.id,
    required this.title,
    required this.description,
    required this.price,
    required this.images,
    required this.category,
    required this.size,
    this.availableSizes = const ['S', 'M', 'L'],
    required this.isAvailable,
    required this.stockQuantity,
    this.rating = 0.0,
    this.reviewCount = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ProductModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    List<String> images = List<String>.from(data['images'] ?? []);
    
    print('Original images from Firestore: $images');
    
    // Use ImageUtils to ensure valid images with fallback mechanism
    images = ImageUtils.ensureValidImages(images);
    
    print('Processed images: $images');
    
    return ProductModel(
      id: doc.id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      price: (data['price'] ?? 0).toDouble(),
      images: images,
      category: data['category'] ?? '',
      size: data['size'] ?? 'Medium',
      availableSizes: List<String>.from(data['availableSizes'] ?? ['S', 'M', 'L']),
      isAvailable: data['isAvailable'] ?? true,
      stockQuantity: data['stockQuantity'] ?? 0,
      rating: (data['rating'] ?? 0).toDouble(),
      reviewCount: data['reviewCount'] ?? 0,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  // Get images with fallback mechanism
  Future<List<String>> getImagesWithFallback() async {
    final List<String> processedImages = [];
    
    for (final imageData in images) {
      try {
        final processedImage = await ImageStorageService.getImageWithFallback(imageData);
        processedImages.add(processedImage);
      } catch (e) {
        print('Error processing image: $e');
        processedImages.add(ImageUtils.getPlaceholderImageUrl());
      }
    }
    
    return processedImages;
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'price': price,
      'images': images,
      'category': category,
      'size': size,
      'availableSizes': availableSizes,
      'isAvailable': isAvailable,
      'stockQuantity': stockQuantity,
      'rating': rating,
      'reviewCount': reviewCount,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  ProductModel copyWith({
    String? id,
    String? title,
    String? description,
    double? price,
    List<String>? images,
    String? category,
    String? size,
    List<String>? availableSizes,
    bool? isAvailable,
    int? stockQuantity,
    double? rating,
    int? reviewCount,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ProductModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      price: price ?? this.price,
      images: images ?? this.images,
      category: category ?? this.category,
      size: size ?? this.size,
      availableSizes: availableSizes ?? this.availableSizes,
      isAvailable: isAvailable ?? this.isAvailable,
      stockQuantity: stockQuantity ?? this.stockQuantity,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
