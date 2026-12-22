import '../../core/routes/app_navigation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sasta_bazar/core/routes/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/image_storage_service.dart';
import '../../core/services/firebase_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/widgets/product_image_widget.dart';

class BannerManagementScreen extends StatefulWidget {
  const BannerManagementScreen({super.key});

  @override
  State<BannerManagementScreen> createState() => _BannerManagementScreenState();
}

class _BannerManagementScreenState extends State<BannerManagementScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _linkController = TextEditingController();

  String? _selectedImagePath;
  bool _isLoading = false;
  bool _isAddingBanner = false;
  Map<String, dynamic>? _editingBanner;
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

  // Banners source (runtime + Firestore persistence)
  final List<Map<String, dynamic>> _banners = [];

  @override
  void initState() {
    super.initState();
    _loadBanners();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _linkController.dispose();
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
          'Banner Management',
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
            onPressed: () => _showAddBannerDialog(),
          ),
        ],
      ),
      body: _banners.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.image_outlined,
                    size: 80,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'No banners available',
                    style: TextStyle(color: Colors.grey, fontSize: 18),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Add your first banner to get started',
                    style: TextStyle(color: Colors.grey, fontSize: 14),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _banners.length,
              itemBuilder: (context, index) {
                final banner = _banners[index];
                return _buildBannerCard(banner);
              },
            ),
    );
  }

  Widget _buildBannerCard(Map<String, dynamic> banner) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          // Banner Image
          Container(
            height: 200,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(12)),
              color: Colors.grey[900],
            ),
            child: ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(12)),
              child: ProductImageWidget(
                imageUrl: banner['imageUrl'],
                width: double.infinity,
                height: 200,
                fit: BoxFit.cover,
              ),
            ),
          ),

          // Banner Info
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        banner['title'],
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: banner['isActive']
                            ? Colors.green.withValues(alpha: 0.2)
                            : Colors.red.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        banner['isActive'] ? 'Active' : 'Inactive',
                        style: TextStyle(
                          color: banner['isActive'] ? Colors.green : Colors.red,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  banner['description'],
                  style: const TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _showEditBannerDialog(banner),
                        icon: const Icon(Icons.edit, size: 16),
                        label: const Text('Edit'),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppTheme.primaryColor),
                          foregroundColor: AppTheme.primaryColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _toggleBannerStatus(banner),
                        icon: Icon(
                          banner['isActive']
                              ? Icons.visibility_off
                              : Icons.visibility,
                          size: 16,
                        ),
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(banner['isActive'] ? 'Hide' : 'Show'),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              banner['isActive'] ? Colors.orange : Colors.green,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _deleteBanner(banner),
                        icon: const Icon(Icons.delete, size: 16),
                        label: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('Delete'),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showAddBannerDialog() {
    _resetForm();
    _isAddingBanner = true;
    _showBannerDialog();
  }

  void _showEditBannerDialog(Map<String, dynamic> banner) {
    _editingBanner = banner;
    _isAddingBanner = false;

    _titleController.text = banner['title'];
    _descriptionController.text = banner['description'];
    _linkController.text = banner['link'];
    _selectedImagePath = banner['imageUrl'];

    _showBannerDialog();
  }

  void _showBannerDialog() {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => _BannerEditorPage(owner: this),
      fullscreenDialog: true,
    ));
  }

  Widget _buildImageSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Banner Image',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: _isLoading ? null : _pickImage,
          child: Container(
            height: 150,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppTheme.surfaceColor,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey),
            ),
            child: _selectedImagePath != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: ProductImageWidget(
                      imageUrl: _selectedImagePath!,
                      width: double.infinity,
                      height: 150,
                      fit: BoxFit.cover,
                    ),
                  )
                : const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_photo_alternate,
                            color: Colors.grey, size: 48),
                        SizedBox(height: 8),
                        Text(
                          'Tap to select image',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      _refreshEditor(() => _isLoading = true);
      try {
        // Store banner image in Hive as base64 data URL (same mechanism as products)
        final dataUrl = await ImageStorageService.processAndStoreImage(image);
        _refreshEditor(() {
          // Save the Hive key so we can retrieve data later; also usable as network/data URL
          _selectedImagePath = dataUrl;
        });
      } catch (e) {
        _refreshEditor(() {
          _selectedImagePath = image.path; // fall back to local path
        });
      } finally {
        if (mounted) _refreshEditor(() => _isLoading = false);
      }
    }
  }

  Future<void> _saveBanner() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedImagePath == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a banner image'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    _refreshEditor(() {
      _isLoading = true;
    });

    try {
      final banner = {
        'id': _editingBanner?['id'] ??
            DateTime.now().millisecondsSinceEpoch.toString(),
        'title': _titleController.text.trim(),
        'description': _descriptionController.text.trim(),
        // Store the Hive key/dataUrl; user client resolves via BannerProvider
        'imageUrl': _selectedImagePath!,
        'link': _linkController.text.trim(),
        'isActive': true,
        'createdAt': DateTime.now(),
      };

      // Persist to Firestore so the user panel can read via BannerProvider
      await FirebaseService.bannersCollection.doc(banner['id']).set({
        'title': banner['title'],
        'description': banner['description'],
        'imageURL': banner['imageUrl'],
        'link': banner['link'],
        'isActive': banner['isActive'],
        'createdAt': Timestamp.fromDate(banner['createdAt']),
      });

      // Update local list for admin UI
      if (_isAddingBanner) {
        _banners.add(banner);
      } else {
        final index =
            _banners.indexWhere((b) => b['id'] == _editingBanner!['id']);
        if (index != -1) {
          _banners[index] = banner;
        }
      }

      Navigator.pop(context);
      _refreshEditor();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isAddingBanner
              ? 'Banner added successfully!'
              : 'Banner updated successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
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
    _linkController.clear();
    _selectedImagePath = null;
    _editingBanner = null;
  }

  Future<void> _loadBanners() async {
    try {
      setState(() => _isLoading = true);
      final snap = await FirebaseService.bannersCollection
          .orderBy('createdAt', descending: true)
          .get();
      _banners
        ..clear()
        ..addAll(snap.docs.map((d) {
          final data = d.data() as Map<String, dynamic>;
          return {
            'id': d.id,
            'title': data['title'] ?? '',
            'description': data['description'] ?? '',
            'imageUrl':
                ImageStorageService.getImageData(data['imageURL'] ?? '') ??
                    (data['imageURL'] ?? ''),
            'link': data['link'],
            'isActive': data['isActive'] ?? true,
            'createdAt': (data['createdAt'] is Timestamp)
                ? (data['createdAt'] as Timestamp).toDate()
                : DateTime.now(),
          };
        }));
    } catch (e) {
      // ignore for now, show empty
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _toggleBannerStatus(Map<String, dynamic> banner) {
    setState(() {
      banner['isActive'] = !banner['isActive'];
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
            'Banner ${banner['isActive'] ? 'activated' : 'deactivated'} successfully!'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _deleteBanner(Map<String, dynamic> banner) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        backgroundColor: AppTheme.surfaceColor,
        title: const Text(
          'Delete Banner',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'Are you sure you want to delete "${banner['title']}"?',
          style: const TextStyle(color: Colors.grey),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _banners.removeWhere((b) => b['id'] == banner['id']);
              });
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Banner deleted successfully!'),
                  backgroundColor: Colors.green,
                ),
              );
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

class _BannerEditorPage extends StatefulWidget {
  final _BannerManagementScreenState owner;
  const _BannerEditorPage({required this.owner});

  @override
  State<_BannerEditorPage> createState() => _BannerEditorPageState();
}

class _BannerEditorPageState extends State<_BannerEditorPage> {
  _BannerManagementScreenState get owner => widget.owner;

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
  Widget build(BuildContext context) => PopScope(
        canPop: !owner._isLoading,
        child: Scaffold(
          backgroundColor: AppTheme.backgroundColor,
          appBar: AppBar(
            backgroundColor: AppTheme.backgroundColor,
            title: Text(owner._isAddingBanner ? 'Add banner' : 'Edit banner'),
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
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Banner artwork',
                            style: TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 12),
                        owner._buildImageSection(),
                        if (owner._isLoading) ...[
                          const SizedBox(height: 12),
                          const LinearProgressIndicator(
                              color: AppTheme.primaryColor),
                          const SizedBox(height: 6),
                          const Text('Preparing image…',
                              style: TextStyle(color: Colors.white70)),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text('Banner details',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: owner._titleController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                        labelText: 'Banner title',
                        prefixIcon: Icon(Icons.title_rounded)),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Enter a banner title'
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
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Enter a description'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: owner._linkController,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                        labelText: 'Link (optional)',
                        prefixIcon: Icon(Icons.link_rounded)),
                  ),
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
                onPressed: owner._isLoading ? null : owner._saveBanner,
                icon: owner._isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : Icon(owner._isAddingBanner
                        ? Icons.add_rounded
                        : Icons.save_rounded),
                label: Text(owner._isLoading
                    ? 'Please wait…'
                    : owner._isAddingBanner
                        ? 'Publish banner'
                        : 'Save changes'),
              ),
            ),
          ),
        ),
      );
}
