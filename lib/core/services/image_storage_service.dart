import 'package:hive_flutter/hive_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import '../utils/image_utils.dart';

class ImageStorageService {
  static const String _hiveBoxName = 'product_images';
  static Box<String>? _hiveBox;

  // Initialize Hive box
  static Future<void> initialize() async {
    try {
      await Hive.initFlutter();
      _hiveBox = await Hive.openBox<String>(_hiveBoxName);
      print('Hive box initialized successfully');
    } catch (e) {
      print('Error initializing Hive: $e');
    }
  }

  // Convert image to base64 and store in Hive
  static Future<String> processAndStoreImage(XFile imageFile) async {
    try {
      print('Processing image: ${imageFile.name}');

      // Check file size (limit to 5MB for base64)
      final fileSize = await imageFile.length();
      if (fileSize > 5 * 1024 * 1024) {
        throw Exception(
            'Image file too large. Please select a file smaller than 5MB.');
      }

      // Read image bytes
      final imageBytes = await imageFile.readAsBytes();
      print('Image bytes loaded: ${imageBytes.length} bytes');

      // Convert to base64
      final base64String = base64Encode(imageBytes);
      final dataUrl = 'data:image/jpeg;base64,$base64String';

      // Generate unique key for storage
      final imageKey =
          '${DateTime.now().millisecondsSinceEpoch}_${imageFile.name.replaceAll(' ', '_')}';

      // Store in Hive
      await _storeImageInHive(imageKey, dataUrl);

      print('Image processed and stored successfully with key: $imageKey');
      return dataUrl;
    } catch (e) {
      print('Error processing image: $e');
      rethrow;
    }
  }

  // Store image locally in Hive
  static Future<void> _storeImageInHive(String key, String imageData) async {
    try {
      if (_hiveBox != null) {
        await _hiveBox!.put(key, imageData);
        print('Image stored in Hive with key: $key');
      }
    } catch (e) {
      print('Error storing image in Hive: $e');
    }
  }

  // Get image with fallback mechanism
  static Future<String> getImageWithFallback(String imageData) async {
    try {
      // If it's already a data URL, return it directly
      if (imageData.startsWith('data:image/')) {
        print('Image is already a data URL');
        return imageData;
      }

      // If it's a key, try to get from Hive
      if (_hiveBox != null && _hiveBox!.containsKey(imageData)) {
        final storedImage = _hiveBox!.get(imageData);
        if (storedImage != null) {
          print('Retrieved image from Hive with key: $imageData');
          return storedImage;
        }
      }

      // If it's a URL, try to validate it
      if (imageData.startsWith('http')) {
        if (await _isUrlAccessible(imageData)) {
          print('Image URL is accessible: $imageData');
          return imageData;
        }
      }
    } catch (e) {
      print('Error retrieving image: $e');
    }

    // Final fallback to placeholder
    print('Using placeholder image as final fallback');
    return ImageUtils.getPlaceholderImageUrl();
  }

  // Check if URL is accessible (simplified check)
  static Future<bool> _isUrlAccessible(String url) async {
    try {
      // For now, we'll assume URLs starting with https are accessible
      // In a real implementation, you might want to make an HTTP HEAD request
      return url.startsWith('https://') || url.startsWith('http://');
    } catch (e) {
      return false;
    }
  }

  // Process multiple images and return data URLs
  static Future<List<String>> processMultipleImages(
      List<XFile> imageFiles) async {
    final List<String> processedImages = [];

    for (final imageFile in imageFiles) {
      try {
        final dataUrl = await processAndStoreImage(imageFile);
        processedImages.add(dataUrl);
      } catch (e) {
        print('Failed to process ${imageFile.name}: $e');
        // Add placeholder for failed processing
        processedImages.add(ImageUtils.getPlaceholderImageUrl());
      }
    }

    return processedImages;
  }

  // Store image data in Hive with a specific key
  static Future<void> storeImageData(String key, String imageData) async {
    await _storeImageInHive(key, imageData);
  }

  // Get image data from Hive by key
  static String? getImageData(String key) {
    try {
      return _hiveBox?.get(key);
    } catch (e) {
      print('Error getting image data from Hive: $e');
      return null;
    }
  }

  // Clean up old images from Hive (optional maintenance)
  static Future<void> cleanupOldImages({int maxAgeInDays = 30}) async {
    try {
      if (_hiveBox == null) return;

      final keysToRemove = <String>[];

      for (final key in _hiveBox!.keys) {
        // This is a simplified cleanup - in practice you might want to store metadata
        // about when images were stored to make better cleanup decisions
        final timestamp = int.tryParse(key.toString().split('_').first);
        if (timestamp != null &&
            DateTime.fromMillisecondsSinceEpoch(timestamp).isBefore(
                DateTime.now().subtract(Duration(days: maxAgeInDays)))) {
          keysToRemove.add(key.toString());
        }
      }

      for (final key in keysToRemove) {
        await _hiveBox!.delete(key);
      }

      print('Cleaned up ${keysToRemove.length} old images from Hive');
    } catch (e) {
      print('Error during Hive cleanup: $e');
    }
  }

  // Get Hive box size for debugging
  static Future<int> getHiveBoxSize() async {
    try {
      return _hiveBox?.length ?? 0;
    } catch (e) {
      print('Error getting Hive box size: $e');
      return 0;
    }
  }

  // Clear all images from Hive (for testing/reset)
  static Future<void> clearHiveImages() async {
    try {
      if (_hiveBox != null) {
        await _hiveBox!.clear();
        print('Cleared all images from Hive');
      }
    } catch (e) {
      print('Error clearing Hive images: $e');
    }
  }

  // Get all stored image keys
  static List<String> getAllImageKeys() {
    try {
      return _hiveBox?.keys.cast<String>().toList() ?? [];
    } catch (e) {
      print('Error getting image keys: $e');
      return [];
    }
  }
}
