import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../services/video_storage_service.dart';

class ReelVideoWidget extends StatefulWidget {
  final String videoUrl;
  final String? thumbnailUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final bool autoPlay;
  final bool showControls;
  final Widget? placeholder;
  final Widget? errorWidget;

  const ReelVideoWidget({
    Key? key,
    required this.videoUrl,
    this.thumbnailUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.autoPlay = false,
    this.showControls = true,
    this.placeholder,
    this.errorWidget,
  }) : super(key: key);

  @override
  State<ReelVideoWidget> createState() => _ReelVideoWidgetState();
}

class _ReelVideoWidgetState extends State<ReelVideoWidget> {
  VideoPlayerController? _controller;
  String? _processedVideoUrl;
  String? _processedThumbnailUrl;
  bool _isLoading = true;
  bool _hasError = false;
  bool _isInitialized = false;
  bool _showOverlay = true;

  @override
  void initState() {
    super.initState();
    _processVideo();
  }

  @override
  void didUpdateWidget(ReelVideoWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoUrl != widget.videoUrl ||
        oldWidget.thumbnailUrl != widget.thumbnailUrl) {
      _processVideo();
    }
  }

  Future<void> _processVideo() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      // Process video URL with fallback (supports Hive keys, data URLs, or network URLs)
      final processedVideo =
          await VideoStorageService.getVideoWithFallback(widget.videoUrl);

      // Process thumbnail URL with fallback if provided
      String? processedThumbnail;
      if (widget.thumbnailUrl != null && widget.thumbnailUrl!.isNotEmpty) {
        processedThumbnail = await VideoStorageService.getThumbnailWithFallback(
            widget.thumbnailUrl!);
      }

      if (mounted) {
        setState(() {
          _processedVideoUrl = processedVideo;
          _processedThumbnailUrl = processedThumbnail;
          _isLoading = false;
        });

        // Only attempt to initialize a controller when we have a real playable source
        if (_processedVideoUrl != null &&
            !_processedVideoUrl!.startsWith('placeholder://')) {
          await _initializeVideoPlayer();
        } else {
          // No playable source; keep as non-error so UI shows thumbnail/placeholder
          setState(() {
            _hasError = false;
            _isInitialized = false;
          });
        }
      }
    } catch (e) {
      print('Error processing video: $e');
      if (mounted) {
        setState(() {
          _hasError = true;
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _initializeVideoPlayer() async {
    try {
      if (_processedVideoUrl == null) return;

      // Dispose previous controller
      await _controller?.dispose();

      // Create new controller based on video type
      if (_processedVideoUrl!.startsWith('data:video/')) {
        // For base64 videos
        if (kIsWeb) {
          // On web, play data URLs directly via network controller
          print('Web platform: playing base64 via data URL');
          _controller =
              VideoPlayerController.networkUrl(Uri.parse(_processedVideoUrl!));
        } else {
          // On mobile/desktop, write to a temp file and play
          print('Non-web platform: converting base64 to temporary file');
          final tempFile = await _createTempVideoFile(_processedVideoUrl!);
          _controller = VideoPlayerController.file(tempFile);
        }
      } else {
        // Handle network URL - but first check if it's a known problematic URL
        if (_processedVideoUrl!.contains('sample-videos.com') ||
            _processedVideoUrl!.contains('commondatastorage.googleapis.com') ||
            _processedVideoUrl!.startsWith('placeholder://')) {
          print(
              'Detected placeholder or problematic video URL, showing thumbnail instead');
          setState(() {
            _isInitialized =
                false; // Don't initialize video player for problematic URLs
          });
          return;
        }

        // Handle network URL
        _controller =
            VideoPlayerController.networkUrl(Uri.parse(_processedVideoUrl!));
      }

      await _controller!.initialize();

      // Listen to playback to show/hide overlay and detect completion
      _controller!.addListener(() {
        if (!mounted) return;
        final controller = _controller!;
        final isPlaying = controller.value.isPlaying;
        final position = controller.value.position;
        final duration = controller.value.duration;
        // Hide overlay while playing, show when paused
        if (_showOverlay == isPlaying) {
          setState(() {
            _showOverlay = !isPlaying;
          });
        }
        // If completed
        if (duration.inMilliseconds > 0 && position >= duration) {
          setState(() {
            _showOverlay = true;
          });
        }
      });

      if (mounted) {
        setState(() {
          _isInitialized = true;
        });

        if (widget.autoPlay) {
          _controller!.play();
        }
      }
    } catch (e) {
      print('Error initializing video player: $e');
      if (mounted) {
        setState(() {
          _hasError = true;
          _isInitialized = false; // Ensure we don't try to show video player
        });
      }
    }
  }

  Uint8List _decodeBase64Video(String base64String) {
    try {
      // Remove data URL prefix if present
      final base64Data = base64String.contains(',')
          ? base64String.split(',')[1]
          : base64String;

      return base64Decode(base64Data);
    } catch (e) {
      print('Error decoding base64 video: $e');
      // Return empty bytes
      return Uint8List(0);
    }
  }

  Future<File> _createTempVideoFile(String base64VideoUrl) async {
    try {
      // Decode base64 video data
      final videoBytes = _decodeBase64Video(base64VideoUrl);

      // Get temporary directory
      final tempDir = await getTemporaryDirectory();

      // Create temporary file
      final tempFile = File(
          '${tempDir.path}/temp_video_${DateTime.now().millisecondsSinceEpoch}.mp4');

      // Write video bytes to temporary file
      await tempFile.writeAsBytes(videoBytes);

      print('Created temporary video file: ${tempFile.path}');
      return tempFile;
    } catch (e) {
      print('Error creating temporary video file: $e');
      rethrow;
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return _buildLoadingWidget();
    }

    if (_hasError) {
      return _buildErrorWidget();
    }

    return _buildVideoWidget();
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
      child: widget.errorWidget ?? _buildPlaceholderWidget(),
    );
  }

  Widget _buildVideoWidget() {
    return Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        borderRadius: widget.borderRadius,
      ),
      child: ClipRRect(
        borderRadius: widget.borderRadius ?? BorderRadius.zero,
        child: Stack(
          children: [
            // Video player or thumbnail
            if (_isInitialized && _controller != null)
              Positioned.fill(
                child: FittedBox(
                  fit: widget.fit,
                  child: SizedBox(
                    width: _controller!.value.size.width,
                    height: _controller!.value.size.height,
                    child: VideoPlayer(_controller!),
                  ),
                ),
              )
            else if (_processedThumbnailUrl != null)
              _buildThumbnailWidget()
            else
              _buildPlaceholderWidget(),

            // Play button overlay
            if (!_isInitialized || _controller == null || _showOverlay)
              Positioned.fill(
                child: Center(
                  child: GestureDetector(
                    onTap: _togglePlayPause,
                    child: Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.6),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.play_arrow,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                  ),
                ),
              ),

            // Video controls
            if (widget.showControls && _isInitialized && _controller != null)
              Positioned(
                bottom: 8,
                left: 8,
                right: 8,
                child: VideoProgressIndicator(
                  _controller!,
                  allowScrubbing: true,
                  colors: VideoProgressColors(
                    playedColor: Colors.white,
                    bufferedColor: Colors.white.withOpacity(0.3),
                    backgroundColor: Colors.white.withOpacity(0.1),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildThumbnailWidget() {
    if (_processedThumbnailUrl!.startsWith('data:image/')) {
      // Data URL thumbnail
      return Image.memory(
        _decodeBase64Image(_processedThumbnailUrl!),
        width: widget.width,
        height: widget.height,
        fit: widget.fit,
        errorBuilder: (context, error, stackTrace) {
          return _buildPlaceholderWidget();
        },
      );
    } else {
      // Network URL thumbnail
      return Image.network(
        _processedThumbnailUrl!,
        width: widget.width,
        height: widget.height,
        fit: widget.fit,
        errorBuilder: (context, error, stackTrace) {
          return _buildPlaceholderWidget();
        },
      );
    }
  }

  Widget _buildPlaceholderWidget() {
    return Container(
      width: widget.width,
      height: widget.height,
      color: Colors.grey[800],
      child: const Center(
        child: Icon(
          Icons.videocam,
          color: Colors.grey,
          size: 48,
        ),
      ),
    );
  }

  Uint8List _decodeBase64Image(String base64String) {
    try {
      final base64Data = base64String.contains(',')
          ? base64String.split(',')[1]
          : base64String;
      return base64Decode(base64Data);
    } catch (e) {
      print('Error decoding base64 image: $e');
      return Uint8List(0);
    }
  }

  void _togglePlayPause() {
    if (_controller == null) return;
    if (_controller!.value.isPlaying) {
      _controller!.pause();
      setState(() {
        _showOverlay = true;
      });
    } else {
      _controller!.play();
      setState(() {
        _showOverlay = false;
      });
    }
  }
}

// Helper widget for displaying multiple reel videos
class ReelVideosWidget extends StatelessWidget {
  final List<Map<String, dynamic>> reels;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final bool showPageIndicator;
  final PageController? pageController;

  const ReelVideosWidget({
    Key? key,
    required this.reels,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.showPageIndicator = false,
    this.pageController,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (reels.isEmpty) {
      return Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: Colors.grey[300],
          borderRadius: borderRadius,
        ),
        child: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.videocam_off,
                color: Colors.grey,
                size: 48,
              ),
              SizedBox(height: 8),
              Text(
                'No reels available',
                style: TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    if (reels.length == 1) {
      return ReelVideoWidget(
        videoUrl: reels.first['videoUrl'] ?? '',
        thumbnailUrl: reels.first['thumbnailUrl'],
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
          itemCount: reels.length,
          itemBuilder: (context, index) {
            return ReelVideoWidget(
              videoUrl: reels[index]['videoUrl'] ?? '',
              thumbnailUrl: reels[index]['thumbnailUrl'],
              width: width,
              height: height,
              fit: fit,
              borderRadius: borderRadius,
            );
          },
        ),
        if (showPageIndicator && reels.length > 1)
          Positioned(
            bottom: 8,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                reels.length,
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
