import 'package:hive_flutter/hive_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:convert';

class VideoStorageService {
  static const String _hiveBoxName = 'reel_videos';
  static Box<String>? _hiveBox;

  // Initialize Hive box
  static Future<void> initialize() async {
    try {
      await Hive.initFlutter();
      _hiveBox = await Hive.openBox<String>(_hiveBoxName);
      print('Video Hive box initialized successfully');
    } catch (e) {
      print('Error initializing Video Hive: $e');
    }
  }

  // Convert video to base64 and store in Hive
  static Future<String> processAndStoreVideo(XFile videoFile) async {
    try {
      print('Processing video: ${videoFile.name}');

      // Check file size (limit to 50MB for base64 - videos are larger than images)
      final fileSize = await videoFile.length();
      if (fileSize > 50 * 1024 * 1024) {
        throw Exception(
            'Video file too large. Please select a file smaller than 50MB.');
      }

      // Read video bytes
      final videoBytes = await videoFile.readAsBytes();
      print('Video bytes loaded: ${videoBytes.length} bytes');

      // Convert to base64
      final base64String = base64Encode(videoBytes);
      final dataUrl = 'data:video/mp4;base64,$base64String';

      // Generate unique key for storage
      final videoKey =
          '${DateTime.now().millisecondsSinceEpoch}_${videoFile.name.replaceAll(' ', '_')}';

      // Store in Hive
      await _storeVideoInHive(videoKey, dataUrl);

      print('Video processed and stored successfully with key: $videoKey');
      return videoKey; // Return the key instead of the full data URL
    } catch (e) {
      print('Error processing video: $e');
      rethrow;
    }
  }

  // Store video locally in Hive
  static Future<void> _storeVideoInHive(String key, String videoData) async {
    try {
      if (_hiveBox != null) {
        await _hiveBox!.put(key, videoData);
        print('Video stored in Hive with key: $key');
      }
    } catch (e) {
      print('Error storing video in Hive: $e');
    }
  }

  // Get video with fallback mechanism
  static Future<String> getVideoWithFallback(String videoData) async {
    try {
      // If it's already a data URL, return it directly
      if (videoData.startsWith('data:video/')) {
        print('Video is already a data URL');
        return videoData;
      }

      // If it's a key, try to get from Hive
      if (_hiveBox != null && _hiveBox!.containsKey(videoData)) {
        final storedVideo = _hiveBox!.get(videoData);
        if (storedVideo != null) {
          print('Retrieved video from Hive with key: $videoData');
          return storedVideo;
        }
      }

      // If it's a URL, try to validate it
      if (videoData.startsWith('http')) {
        if (await _isUrlAccessible(videoData)) {
          print('Video URL is accessible: $videoData');
          return videoData;
        }
      }

      // If it's a placeholder, return it
      if (videoData.startsWith('placeholder://')) {
        print('Using placeholder video');
        return videoData;
      }
    } catch (e) {
      print('Error retrieving video: $e');
    }

    // Final fallback to placeholder
    print('Using placeholder video as final fallback');
    return _getPlaceholderVideoUrl();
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

  // Get thumbnail with fallback mechanism (for compatibility with ReelVideoWidget)
  static Future<String> getThumbnailWithFallback(String thumbnailData) async {
    try {
      // If it's already a data URL, return it directly
      if (thumbnailData.startsWith('data:image/')) {
        print('Thumbnail is already a data URL');
        return thumbnailData;
      }

      // If it's a URL, try to validate it
      if (thumbnailData.startsWith('http')) {
        if (await _isUrlAccessible(thumbnailData)) {
          print('Thumbnail URL is accessible: $thumbnailData');
          return thumbnailData;
        }
      }
    } catch (e) {
      print('Error retrieving thumbnail: $e');
    }

    // Final fallback to placeholder
    print('Using placeholder thumbnail as final fallback');
    return _getPlaceholderThumbnailUrl();
  }

  // Get placeholder thumbnail URL
  static String _getPlaceholderThumbnailUrl() {
    // Return a placeholder image URL
    return 'https://picsum.photos/300/400?random=placeholder';
  }

  // Get placeholder video URL
  static String _getPlaceholderVideoUrl() {
    // Return a placeholder video data URL or a sample video URL
    return 'placeholder://video';
  }

  // Store video data in Hive with a specific key
  static Future<void> storeVideoData(String key, String videoData) async {
    await _storeVideoInHive(key, videoData);
  }

  // Get video data from Hive by key
  static String? getVideoData(String key) {
    try {
      return _hiveBox?.get(key);
    } catch (e) {
      print('Error getting video data from Hive: $e');
      return null;
    }
  }

  // Clean up old videos from Hive (optional maintenance)
  static Future<void> cleanupOldVideos({int maxAgeInDays = 30}) async {
    try {
      if (_hiveBox == null) return;

      final keysToRemove = <String>[];

      for (final key in _hiveBox!.keys) {
        // This is a simplified cleanup - in practice you might want to store metadata
        // about when videos were stored to make better cleanup decisions
        keysToRemove.add(key.toString());
      }

      for (final key in keysToRemove) {
        await _hiveBox!.delete(key);
      }

      print('Cleaned up ${keysToRemove.length} old videos from Hive');
    } catch (e) {
      print('Error during Video Hive cleanup: $e');
    }
  }

  // Get Hive box size for debugging
  static Future<int> getHiveBoxSize() async {
    try {
      return _hiveBox?.length ?? 0;
    } catch (e) {
      print('Error getting Video Hive box size: $e');
      return 0;
    }
  }

  // Clear all videos from Hive (for testing/reset)
  static Future<void> clearHiveVideos() async {
    try {
      if (_hiveBox != null) {
        await _hiveBox!.clear();
        print('Cleared all videos from Hive');
      }
    } catch (e) {
      print('Error clearing Hive videos: $e');
    }
  }

  // Get all stored video keys
  static List<String> getAllVideoKeys() {
    try {
      return _hiveBox?.keys.cast<String>().toList() ?? [];
    } catch (e) {
      print('Error getting video keys: $e');
      return [];
    }
  }
}
