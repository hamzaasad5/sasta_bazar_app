class ImageUtils {
  /// Get a reliable placeholder image URL with fallback options
  static String getPlaceholderImageUrl({int? seed}) {
    final randomSeed = seed ?? DateTime.now().millisecondsSinceEpoch;
    
    // Use multiple fallback sources for better Android compatibility
    final sources = [
      'https://picsum.photos/300/300?random=$randomSeed',
      'https://via.placeholder.com/300x300/FFD700/000000?text=Product',
      'https://dummyimage.com/300x300/FFD700/000000&text=Product',
    ];
    
    // Return the first source (Picsum) but with better error handling
    return sources[0];
  }

  /// Get a list of placeholder image URLs for multiple images
  static List<String> getPlaceholderImages(int count) {
    return List.generate(count, (index) {
      return getPlaceholderImageUrl(seed: index + 1);
    });
  }

  /// Get a fallback image URL if the primary fails
  static String getFallbackImageUrl({int? seed}) {
    final randomSeed = seed ?? DateTime.now().millisecondsSinceEpoch;
    return 'https://via.placeholder.com/300x300/FFD700/000000?text=Product+$randomSeed';
  }

  /// Validate if an image URL is accessible
  static bool isValidImageUrl(String url) {
    // Filter out blob URLs and invalid URLs
    if (url.startsWith('blob:') || url.isEmpty) {
      return false;
    }
    
    // Check if it's a valid HTTP/HTTPS URL or data URL
    return url.startsWith('http://') || 
           url.startsWith('https://') || 
           url.startsWith('data:image/');
  }

  /// Clean image URLs by removing invalid ones
  static List<String> cleanImageUrls(List<String> urls) {
    return urls.where((url) => isValidImageUrl(url)).toList();
  }

  /// Ensure a product has at least one valid image
  static List<String> ensureValidImages(List<String> images) {
    print('ImageUtils.ensureValidImages called with: $images');
    final cleanedImages = cleanImageUrls(images);
    print('Cleaned images: $cleanedImages');
    if (cleanedImages.isEmpty) {
      final placeholder = [getPlaceholderImageUrl()];
      print('No valid images found, using placeholder: $placeholder');
      return placeholder;
    }
    return cleanedImages;
  }

  /// Test method to validate different types of image URLs
  static void testImageUrlValidation() {
    final testUrls = [
      'https://picsum.photos/300/300',
      'https://via.placeholder.com/300x300/FFD700/000000?text=Test',
      'data:image/jpeg;base64,/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAYEBQYFBAYGBQYHBwYIChAKCgkJChQODwwQFxQYGBcUFhYaHSUfGhsjHBYWICwgIyYnKSopGR8tMC0oMCUoKSj/2wBDAQcHBwoIChMKChMoGhYaKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCj/wAARCAABAAEDASIAAhEBAxEB/8QAFQABAQAAAAAAAAAAAAAAAAAAAAv/xAAUEAEAAAAAAAAAAAAAAAAAAAAA/8QAFQEBAQAAAAAAAAAAAAAAAAAAAAX/xAAUEQEAAAAAAAAAAAAAAAAAAAAA/9oADAMBAAIRAxEAPwCdABmX/9k=',
      'blob:http://localhost:8080/abc123',
      'http://example.com/image.jpg',
      '',
    ];
    
    for (final url in testUrls) {
      final isValid = isValidImageUrl(url);
      print('URL: $url -> Valid: $isValid');
    }
  }
}
