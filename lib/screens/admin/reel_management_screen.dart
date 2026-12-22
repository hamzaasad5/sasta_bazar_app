import '../../core/routes/app_navigation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/routes/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/providers/reel_provider.dart';
import '../../core/models/reel.dart';
import '../../core/widgets/reel_video_widget.dart';
import '../../core/services/video_storage_service.dart';
import '../../core/providers/category_provider.dart';

class ReelManagementScreen extends StatefulWidget {
  const ReelManagementScreen({super.key});

  @override
  State<ReelManagementScreen> createState() => _ReelManagementScreenState();
}

class _ReelManagementScreenState extends State<ReelManagementScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _stockController = TextEditingController();
  final _categoryController = TextEditingController();
  final _sizeController = TextEditingController();
  final _sizesInputController = TextEditingController();
  List<String> _selectedSizes = [];

  String? _selectedVideoPath;
  bool _isLoading = false;
  double? _videoUploadProgress;
  Reel? _editingReel;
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ReelProvider>().ensureLoaded();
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
          'Reel Management',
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
            onPressed: () => _showAddReelDialog(),
          ),
        ],
      ),
      body: Consumer<ReelProvider>(
        builder: (context, reelProvider, child) {
          if (reelProvider.isLoading) {
            return const Center(
              child: CircularProgressIndicator(color: AppTheme.primaryColor),
            );
          }

          if (reelProvider.error != null) {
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
                    'Error: ${reelProvider.error}',
                    style: const TextStyle(color: Colors.red, fontSize: 16),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => reelProvider.loadReels(),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          if (reelProvider.reels.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.videocam_off,
                    size: 80,
                    color: Colors.grey,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'No reels found',
                    style: TextStyle(color: Colors.grey, fontSize: 18),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () => _showAddReelDialog(),
                    icon: const Icon(Icons.add),
                    label: const Text('Add First Reel'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      foregroundColor: Colors.black,
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: reelProvider.reels.length,
            itemBuilder: (context, index) {
              final reel = reelProvider.reels[index];
              return _buildReelCard(reel);
            },
          );
        },
      ),
    );
  }

  Widget _buildReelCard(Reel reel) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      color: AppTheme.cardColor,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Video Thumbnail
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: Colors.grey[800],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: ReelVideoWidget(
                      videoUrl: reel.videoUrl,
                      thumbnailUrl: reel.thumbnailUrl,
                      width: 80,
                      height: 80,
                      fit: BoxFit.cover,
                      autoPlay: false,
                      showControls: false,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                // Reel Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        reel.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        reel.description,
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 14,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryColor,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              reel.category,
                              style: const TextStyle(
                                color: Colors.black,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.grey[700],
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Sizes: ${reel.availableSizes.join(', ')}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.blue[700],
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '₨${reel.price.toStringAsFixed(2)}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: reel.stockQuantity > 0
                                  ? Colors.green[700]
                                  : Colors.red[700],
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Stock: ${reel.stockQuantity}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Action Buttons
                Column(
                  children: [
                    IconButton(
                      icon:
                          const Icon(Icons.edit, color: AppTheme.primaryColor),
                      onPressed: () => _editReel(reel),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => _deleteReel(reel.id),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showAddReelDialog({bool reset = true}) {
    if (reset) _resetForm();
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => _ReelEditorPage(owner: this),
      fullscreenDialog: true,
    ));
  }

  Future<void> _pickVideo() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? video = await picker.pickVideo(source: ImageSource.gallery);

      if (video != null) {
        if (!mounted) return;
        final fileSize = await video.length();
        if (fileSize > VideoStorageService.maximumUploadSizeBytes) {
          final sizeInMb = (fileSize / (1024 * 1024)).toStringAsFixed(1);
          _showToast(
            'This video is $sizeInMb MB. Choose a video under 50 MB.',
            isError: true,
          );
          return;
        }
        _refreshEditor(() {
          _isLoading = true;
          _videoUploadProgress = 0;
        });

        try {
          print('Processing video: ${video.name}');

          final videoDataUrl = await VideoStorageService.processAndStoreVideo(
            video,
            onProgress: (progress) {
              _refreshEditor(() => _videoUploadProgress = progress);
            },
          );

          if (!mounted) return;
          _refreshEditor(() {
            _selectedVideoPath = videoDataUrl;
            _isLoading = false;
            _videoUploadProgress = null;
          });

          print('Video processed successfully');

          _showToast('Video uploaded and ready to publish.');
        } catch (e) {
          print('Error processing video: $e');
          if (!mounted) return;
          _refreshEditor(() {
            _isLoading = false;
            _videoUploadProgress = null;
          });

          _showToast('Video upload failed: ${_friendlyError(e)}',
              isError: true);
        }
      } else {
        print('No video selected');
      }
    } catch (e) {
      print('Error picking video: $e');
      if (!mounted) return;
      _showToast('Could not open your videos. Please try again.',
          isError: true);
    }
  }

  Future<void> _saveReel() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Check if we have valid video URL
    if (_selectedVideoPath == null) {
      _showToast('Choose and upload a video before publishing.', isError: true);
      return;
    }

    // Check if at least one size is selected
    if (_selectedSizes.isEmpty) {
      _showToast('Add at least one available size.', isError: true);
      return;
    }

    _refreshEditor(() {
      _isLoading = true;
    });

    try {
      final reelProvider = context.read<ReelProvider>();

      print('Saving reel with:');
      print('Title: ${_titleController.text.trim()}');
      print('Description: ${_descriptionController.text.trim()}');
      print('Price: ${_priceController.text.trim()}');
      print('Stock: ${_stockController.text.trim()}');
      print('Category: ${_categoryController.text.trim()}');
      print('Selected sizes: $_selectedSizes');
      print('Video URL: $_selectedVideoPath');

      if (_editingReel != null) {
        // Update existing reel
        await reelProvider.updateReel(
          id: _editingReel!.id,
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          category: _categoryController.text.trim(),
          size: _selectedSizes.isNotEmpty ? _selectedSizes.first : 'M',
          availableSizes: _selectedSizes,
          price: double.parse(_priceController.text.trim()),
          stockQuantity: int.parse(_stockController.text.trim()),
          videoUrl: _selectedVideoPath != _editingReel!.videoUrl
              ? _selectedVideoPath
              : null,
        );
        _showToast('Product reel updated successfully.');
      } else {
        // Add new reel
        await reelProvider.addReel(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          videoUrl: _selectedVideoPath!,
          thumbnailUrl: null,
          category: _categoryController.text.trim(),
          size: _selectedSizes.isNotEmpty ? _selectedSizes.first : 'M',
          availableSizes: _selectedSizes,
          price: double.parse(_priceController.text.trim()),
          stockQuantity: int.parse(_stockController.text.trim()),
        );
        _showToast('Product reel published successfully.');
      }

      Navigator.of(context).pop();
    } catch (e) {
      print('Error saving reel: $e');
      _showToast('Could not save the reel: ${_friendlyError(e)}',
          isError: true);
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
    _selectedVideoPath = null;
    _selectedSizes = [];
    _editingReel = null;
  }

  void _editReel(Reel reel) {
    _titleController.text = reel.title;
    _descriptionController.text = reel.description;
    _priceController.text = reel.price.toString();
    _stockController.text = reel.stockQuantity.toString();
    _categoryController.text = reel.category;
    _sizeController.text = reel.size;
    _selectedSizes = List<String>.from(reel.availableSizes);
    _sizesInputController.text = _selectedSizes.join(', ');
    _selectedVideoPath = reel.videoUrl;
    _editingReel = reel;

    _showAddReelDialog(reset: false);
  }

  Future<void> _deleteReel(String reelId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        backgroundColor: AppTheme.cardColor,
        title: const Text(
          'Delete Reel',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'Are you sure you want to delete this reel? This action cannot be undone.',
          style: TextStyle(color: Colors.grey),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await context.read<ReelProvider>().deleteReel(reelId);
        _showToast('Product reel deleted.');
      } catch (e) {
        _showToast('Could not delete the reel: ${_friendlyError(e)}',
            isError: true);
      }
    }
  }

  void _showToast(String message, {bool isError = false}) {
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        duration: const Duration(seconds: 3),
        backgroundColor: AppTheme.surfaceColor,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 18),
        content: Row(
          children: [
            Icon(
              isError
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_outline,
              color: isError ? AppTheme.errorColor : AppTheme.primaryColor,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(message, style: const TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ));
  }

  String _friendlyError(Object error) {
    final text = error.toString();
    if (text.contains('storage/unauthorized') ||
        text.contains('permission-denied')) {
      return 'Firebase Storage denied the upload. Check the Storage rules and admin role.';
    }
    if (text.contains('storage/bucket-not-found') ||
        text.contains('no-default-bucket')) {
      return 'Firebase Storage is not set up for this project yet.';
    }
    if (text.contains('storage/unknown') || text.contains('network')) {
      return 'Check your internet connection and Firebase Storage setup.';
    }
    return text.replaceFirst('Exception: ', '').replaceFirst('Bad state: ', '');
  }
}

class _ReelEditorPage extends StatefulWidget {
  final _ReelManagementScreenState owner;
  const _ReelEditorPage({required this.owner});

  @override
  State<_ReelEditorPage> createState() => _ReelEditorPageState();
}

class _ReelEditorPageState extends State<_ReelEditorPage> {
  _ReelManagementScreenState get owner => widget.owner;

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
    final isEditing = owner._editingReel != null;
    final categories = owner.context.read<CategoryProvider>().categories;
    return PopScope(
      canPop: !owner._isLoading,
      child: Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        appBar: AppBar(
          backgroundColor: AppTheme.backgroundColor,
          title: Text(isEditing ? 'Edit product reel' : 'Upload product reel'),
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
                    border:
                        Border.all(color: Colors.white.withValues(alpha: .06)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Product video',
                          style: TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      const Text(
                          'Choose a short video to showcase this product.',
                          style: TextStyle(color: Colors.white60)),
                      const SizedBox(height: 14),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          height: 190,
                          width: double.infinity,
                          color: AppTheme.surfaceColor,
                          child: owner._selectedVideoPath == null
                              ? const Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.video_call_outlined,
                                        size: 42, color: AppTheme.primaryColor),
                                    SizedBox(height: 8),
                                    Text('No video selected',
                                        style:
                                            TextStyle(color: Colors.white70)),
                                  ],
                                )
                              : ReelVideoWidget(
                                  videoUrl: owner._selectedVideoPath!,
                                  width: double.infinity,
                                  height: 190,
                                  fit: BoxFit.cover,
                                  autoPlay: false,
                                  showControls: true,
                                ),
                        ),
                      ),
                      if (owner._videoUploadProgress != null) ...[
                        const SizedBox(height: 12),
                        LinearProgressIndicator(
                            value: owner._videoUploadProgress,
                            color: AppTheme.primaryColor),
                        const SizedBox(height: 6),
                        Text(
                            'Uploading ${((owner._videoUploadProgress ?? 0) * 100).round()}%',
                            style: const TextStyle(color: Colors.white70)),
                      ],
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: owner._isLoading ? null : owner._pickVideo,
                          icon: const Icon(Icons.video_library_outlined),
                          label: Text(owner._selectedVideoPath == null
                              ? 'Choose video'
                              : 'Replace video'),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text('MP4, MOV or WebM · maximum 50 MB',
                          style:
                              TextStyle(color: Colors.white54, fontSize: 12)),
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
              onPressed: owner._isLoading ? null : owner._saveReel,
              icon: owner._isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : Icon(
                      isEditing ? Icons.save_rounded : Icons.publish_rounded),
              label: Text(owner._isLoading
                  ? 'Please wait…'
                  : isEditing
                      ? 'Save changes'
                      : 'Publish reel'),
            ),
          ),
        ),
      ),
    );
  }
}
