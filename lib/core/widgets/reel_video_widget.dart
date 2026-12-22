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

Uint8List _decodeBase64Video(String base64String) {
  final base64Data =
      base64String.contains(',') ? base64String.split(',').last : base64String;
  return base64Decode(base64Data);
}

class _ReelVideoWidgetState extends State<ReelVideoWidget>
    with WidgetsBindingObserver {
  VideoPlayerController? _controller;
  String? _processedVideoUrl;
  String? _processedThumbnailUrl;
  bool _isLoading = true;
  bool _hasError = false;
  String? _errorMessage;
  bool _isInitialized = false;
  bool _showOverlay = true;
  bool _isRouteActive = true;
  int _sourceGeneration = 0;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed &&
        (_controller?.value.isPlaying ?? false)) {
      _controller?.pause();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isActive = TickerMode.of(context);
    if (_isRouteActive == isActive) return;
    _isRouteActive = isActive;
    if (!isActive) {
      _controller?.pause();
    } else if (widget.autoPlay) {
      _startPlayback(playWhenReady: true);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _processVideo();
  }

  @override
  void didUpdateWidget(ReelVideoWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoUrl != widget.videoUrl ||
        oldWidget.thumbnailUrl != widget.thumbnailUrl) {
      _processVideo();
    } else if (oldWidget.autoPlay != widget.autoPlay) {
      if (widget.autoPlay) {
        _startPlayback(playWhenReady: true);
      } else {
        _controller?.pause();
      }
    }
  }

  Future<void> _processVideo() async {
    final generation = ++_sourceGeneration;
    final previousController = _controller;
    _controller = null;
    _isInitialized = false;
    await previousController?.dispose();
    if (!mounted || generation != _sourceGeneration) return;
    setState(() {
      _isLoading = true;
      _hasError = false;
      _errorMessage = null;
      _showOverlay = true;
    });

    try {
      // Resolve only the preview image here. Reading a Hive video can load
      // tens of megabytes, so defer it until this reel is actually played.
      String? processedThumbnail;
      if (widget.thumbnailUrl != null && widget.thumbnailUrl!.isNotEmpty) {
        processedThumbnail = await VideoStorageService.getThumbnailWithFallback(
            widget.thumbnailUrl!);
      }

      if (mounted && generation == _sourceGeneration) {
        setState(() {
          _processedVideoUrl = null;
          _processedThumbnailUrl = processedThumbnail;
          _isLoading = false;
        });

        // Keep lists and off-screen reels lightweight. Initialize a decoder only
        // for the visible autoplaying reel or after the user taps the preview.
        if (widget.autoPlay && _isRouteActive) {
          await _startPlayback(playWhenReady: true);
        }
      }
    } catch (e) {
      print('Error processing video: $e');
      if (mounted && generation == _sourceGeneration) {
        setState(() {
          _hasError = true;
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _startPlayback({bool playWhenReady = false}) async {
    if (!mounted || !_isRouteActive) return;
    if (_isInitialized && _controller != null) {
      if (playWhenReady) {
        await _controller!.play();
        if (mounted) setState(() => _showOverlay = false);
      }
      return;
    }
    if (_controller != null || _isLoading) return;
    final generation = _sourceGeneration;
    String? source = _processedVideoUrl;
    VideoPlayerController? controller;
    try {
      setState(() => _isLoading = true);
      source ??=
          await VideoStorageService.getVideoWithFallback(widget.videoUrl);
      if (!mounted || generation != _sourceGeneration) return;
      _processedVideoUrl = source;
      if (source.startsWith('placeholder://')) {
        _processedVideoUrl = null;
        setState(() {
          _isLoading = false;
          _hasError = true;
          _errorMessage = widget.videoUrl.isEmpty
              ? 'This reel has no video attached.'
              : 'This video is only on the uploader’s device. Ask the store to upload it again.';
        });
        return;
      }

      // Create new controller based on video type
      if (source.startsWith('data:video/')) {
        // For base64 videos
        if (kIsWeb) {
          // On web, play data URLs directly via network controller
          print('Web platform: playing base64 via data URL');
          controller = VideoPlayerController.networkUrl(Uri.parse(source));
        } else {
          // On mobile/desktop, write to a temp file and play
          final tempFile = await _createTempVideoFile(source);
          if (!mounted || generation != _sourceGeneration) return;
          controller = VideoPlayerController.file(tempFile);
        }
      } else {
        controller = VideoPlayerController.networkUrl(Uri.parse(source));
      }

      final initializedController = controller;
      await initializedController.initialize();
      if (!mounted || generation != _sourceGeneration) {
        await initializedController.dispose();
        return;
      }
      _controller = initializedController;

      // Listen to playback to show/hide overlay and detect completion
      initializedController.addListener(() {
        if (!mounted) return;
        final isPlaying = initializedController.value.isPlaying;
        final position = initializedController.value.position;
        final duration = initializedController.value.duration;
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
          _isLoading = false;
          _showOverlay = !playWhenReady || !_isRouteActive;
        });

        if (playWhenReady && _isRouteActive) {
          await initializedController.play();
        }
      }
    } catch (e) {
      print('Error initializing video player: $e');
      await controller?.dispose();
      if (_controller == controller) _controller = null;
      if (mounted && generation == _sourceGeneration) {
        setState(() {
          _hasError = true;
          _errorMessage =
              'Video could not start. Check your connection and try again.';
          _isLoading = false;
          _isInitialized = false; // Ensure we don't try to show video player
        });
      }
    }
  }

  Future<File> _createTempVideoFile(String base64VideoUrl) async {
    try {
      // Keep large data URLs from blocking Flutter's UI isolate.
      final videoBytes = await compute(_decodeBase64Video, base64VideoUrl);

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
    _sourceGeneration++;
    WidgetsBinding.instance.removeObserver(this);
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
      child: widget.errorWidget ??
          Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline,
                      color: Colors.white70, size: 32),
                  const SizedBox(height: 8),
                  Text(
                    _errorMessage ?? 'Video could not be played.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70),
                  ),
                  if (_processedVideoUrl != null &&
                      !_processedVideoUrl!.startsWith('placeholder://')) ...[
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () {
                        setState(() {
                          _hasError = false;
                          _errorMessage = null;
                        });
                        _startPlayback(playWhenReady: true);
                      },
                      icon: const Icon(Icons.refresh, color: Colors.white),
                      label: const Text('Try again',
                          style: TextStyle(color: Colors.white)),
                    ),
                  ],
                ],
              ),
            ),
          ),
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
                      child: _isLoading
                          ? const Padding(
                              padding: EdgeInsets.all(18),
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(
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
    if (_controller == null) {
      _startPlayback(playWhenReady: true);
      return;
    }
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
