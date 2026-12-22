import '../../core/routes/app_navigation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/routes/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/providers/category_provider.dart';

class CategoryManagementScreen extends StatefulWidget {
  const CategoryManagementScreen({super.key});

  @override
  State<CategoryManagementScreen> createState() =>
      _CategoryManagementScreenState();
}

class _CategoryManagementScreenState extends State<CategoryManagementScreen> {
  final TextEditingController _controller = TextEditingController();
  final TextEditingController _editController = TextEditingController();
  String? _editingCategory;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<CategoryProvider>().ensureLoaded();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _editController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppTheme.backgroundColor,
        elevation: 0,
        title: const Text('Manage Categories',
            style: TextStyle(color: Colors.white)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => AppNavigation.back(context,
              fallback: AppRoutesConst.adminDashboard),
        ),
      ),
      body: Consumer<CategoryProvider>(
        builder: (context, provider, child) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        style: const TextStyle(color: Colors.white),
                        decoration: const InputDecoration(
                          hintText: 'New category name',
                          hintStyle: TextStyle(color: Colors.grey),
                          border: OutlineInputBorder(),
                          enabledBorder: OutlineInputBorder(
                            borderSide: BorderSide(color: Colors.grey),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderSide:
                                BorderSide(color: AppTheme.primaryColor),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: provider.isLoading
                          ? null
                          : () async {
                              final name = _controller.text.trim();
                              if (name.isEmpty) return;
                              await context
                                  .read<CategoryProvider>()
                                  .addCategory(name);
                              _controller.clear();
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        foregroundColor: Colors.black,
                      ),
                      child: provider.isLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.black),
                            )
                          : const Text('Add'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Clear all categories button
                if (provider.categories.isNotEmpty)
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: provider.isLoading
                              ? null
                              : () => _showClearAllDialog(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.clear_all, size: 18),
                          label: const Text('Clear All Categories'),
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 24),
                Expanded(
                  child: provider.isLoading
                      ? const Center(
                          child: CircularProgressIndicator(
                              color: AppTheme.primaryColor))
                      : ListView.separated(
                          itemCount: provider.categories.length,
                          separatorBuilder: (_, __) =>
                              const Divider(color: Colors.grey),
                          itemBuilder: (context, index) {
                            final cat = provider.categories[index];
                            final isDefault = provider.isDefaultCategory(cat);
                            return ListTile(
                              title: _editingCategory == cat
                                  ? TextField(
                                      controller: _editController,
                                      style:
                                          const TextStyle(color: Colors.white),
                                      decoration: const InputDecoration(
                                        hintText: 'Category name',
                                        hintStyle:
                                            TextStyle(color: Colors.grey),
                                        border: OutlineInputBorder(),
                                        enabledBorder: OutlineInputBorder(
                                          borderSide:
                                              BorderSide(color: Colors.grey),
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderSide: BorderSide(
                                              color: AppTheme.primaryColor),
                                        ),
                                        contentPadding: EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 4),
                                      ),
                                      autofocus: true,
                                    )
                                  : Text(cat,
                                      style:
                                          const TextStyle(color: Colors.white)),
                              trailing: _editingCategory == cat
                                  ? Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: const Icon(Icons.check,
                                              color: Colors.green),
                                          onPressed: () => _saveEdit(cat),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.close,
                                              color: Colors.red),
                                          onPressed: () => _cancelEdit(),
                                        ),
                                      ],
                                    )
                                  : Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: const Icon(Icons.edit,
                                              color: AppTheme.primaryColor),
                                          onPressed: () => _startEdit(cat),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.delete,
                                              color: Colors.red),
                                          onPressed: () =>
                                              _showDeleteDialog(cat, isDefault),
                                        ),
                                      ],
                                    ),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _startEdit(String category) {
    setState(() {
      _editingCategory = category;
      _editController.text = category;
    });
  }

  void _cancelEdit() {
    setState(() {
      _editingCategory = null;
      _editController.clear();
    });
  }

  Future<void> _saveEdit(String oldCategory) async {
    final newName = _editController.text.trim();
    if (newName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Category name cannot be empty'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (newName == oldCategory) {
      _cancelEdit();
      return;
    }

    try {
      await context
          .read<CategoryProvider>()
          .updateCategory(oldCategory, newName);
      _cancelEdit();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Category updated to "$newName"'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error updating category: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showDeleteDialog(String category, bool isDefault) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        backgroundColor: AppTheme.surfaceColor,
        title: Text(
          'Delete Category',
          style: const TextStyle(color: Colors.white),
        ),
        content: Text(
          isDefault
              ? 'Are you sure you want to delete the default category "$category"? This will remove it from the system.'
              : 'Are you sure you want to delete "$category"? This action cannot be undone.',
          style: const TextStyle(color: Colors.white),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Colors.grey),
            ),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await _deleteCategory(category);
            },
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteCategory(String category) async {
    try {
      await context.read<CategoryProvider>().deleteCategory(category);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Category "$category" deleted'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error deleting category: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showClearAllDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        backgroundColor: AppTheme.surfaceColor,
        title: const Text(
          'Clear All Categories',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'Are you sure you want to delete ALL categories including any default categories? This will completely reset the categories collection and remove all categories from the database. This action cannot be undone.',
          style: TextStyle(color: Colors.white),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Colors.grey),
            ),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await _clearAllCategories();
            },
            child: const Text(
              'Clear All',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _clearAllCategories() async {
    try {
      // Use the new reset method to completely clear the collection
      await context.read<CategoryProvider>().resetCategoriesCollection();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('All categories completely removed from database'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error clearing categories: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
