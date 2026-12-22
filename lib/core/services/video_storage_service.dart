import 'package:hive_flutter/hive_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import 'firebase_service.dart';

class VideoStorageService {
  static const String _hiveBoxName = 'reel_videos';
  static const int maximumUploadSizeBytes = 50 * 1024 * 1024;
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

  // Upload videos to shared storage so every customer can play the reel.
  static Future<String> processAndStoreVideo(
    XFile videoFile, {
    ValueChanged<double>? onProgress,
  }) async {
    try {
      final user = FirebaseService.auth.currentUser;
      if (user == null) {
        throw StateError('Sign in as an admin before uploading a reel.');
      }

      final fileSize = await videoFile.length();
      if (fileSize == 0) throw Exception('The selected video is empty.');
      if (fileSize > maximumUploadSizeBytes) {
        throw Exception(
            'Video file too large. Please select a video smaller than 50MB.');
      }

      final extension = videoFile.name.split('.').last.toLowerCase();
      final contentType = switch (extension) {
        'mov' => 'video/quicktime',
        'webm' => 'video/webm',
        'm4v' => 'video/x-m4v',
        _ => 'video/mp4',
      };
      final safeName =
          videoFile.name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final path =
          'reels/${user.uid}/${DateTime.now().microsecondsSinceEpoch}_$safeName';
      final task = FirebaseService.storage.ref(path).putFile(
            File(videoFile.path),
            SettableMetadata(contentType: contentType),
          );
      final subscription = task.snapshotEvents.listen((snapshot) {
        if (snapshot.totalBytes > 0) {
          onProgress?.call(snapshot.bytesTransferred / snapshot.totalBytes);
        }
      });
      try {
        final snapshot = await task;
        onProgress?.call(1);
        return await snapshot.ref.getDownloadURL();
      } finally {
        await subscription.cancel();
      }
    } catch (e) {
      debugPrint('Video upload failed: $e');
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
      // Shared URLs must be passed through before checking local legacy storage.
      if (videoData.startsWith('https://') || videoData.startsWith('http://')) {
        return videoData;
      }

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
