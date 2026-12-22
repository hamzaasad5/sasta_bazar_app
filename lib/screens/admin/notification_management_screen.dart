import '../../core/routes/app_navigation.dart';
import 'package:flutter/material.dart';
import '../../core/routes/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/push_notification_service.dart';

class NotificationManagementScreen extends StatefulWidget {
  const NotificationManagementScreen({super.key});

  @override
  State<NotificationManagementScreen> createState() =>
      _NotificationManagementScreenState();
}

class _NotificationManagementScreenState
    extends State<NotificationManagementScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _messageController = TextEditingController();

  bool _isLoading = false;
  bool _isAddingNotification = false;
  Map<String, dynamic>? _editingNotification;
  String _selectedType = 'announcement';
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

  final List<Map<String, dynamic>> _notifications = [];

  final List<String> _notificationTypes = [
    'promotion',
    'announcement',
    'order',
    'general'
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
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
          'Notification Management',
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
            onPressed: () => _showAddNotificationDialog(),
          ),
        ],
      ),
      body: _notifications.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.notifications_outlined,
                    size: 80,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'No notifications available',
                    style: TextStyle(color: Colors.grey, fontSize: 18),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Add your first notification to get started',
                    style: TextStyle(color: Colors.grey, fontSize: 14),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _notifications.length,
              itemBuilder: (context, index) {
                final notification = _notifications[index];
                return _buildNotificationCard(notification);
              },
            ),
    );
  }

  Widget _buildNotificationCard(Map<String, dynamic> notification) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _getTypeColor(notification['type'])
                        .withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    _getTypeIcon(notification['type']),
                    color: _getTypeColor(notification['type']),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        notification['title'],
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        notification['type'].toUpperCase(),
                        style: TextStyle(
                          color: _getTypeColor(notification['type']),
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: notification['isActive']
                        ? Colors.green.withValues(alpha: 0.2)
                        : Colors.red.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    notification['isActive'] ? 'Active' : 'Inactive',
                    style: TextStyle(
                      color:
                          notification['isActive'] ? Colors.green : Colors.red,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              notification['message'],
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  Icons.schedule,
                  color: Colors.grey,
                  size: 16,
                ),
                const SizedBox(width: 4),
                Text(
                  _formatDate(notification['createdAt']),
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
                const Spacer(),
                if (notification['sentAt'] != null) ...[
                  Icon(
                    Icons.send,
                    color: Colors.green,
                    size: 16,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Sent',
                    style: const TextStyle(color: Colors.green, fontSize: 12),
                  ),
                ] else ...[
                  Icon(
                    Icons.schedule_send,
                    color: Colors.orange,
                    size: 16,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Pending',
                    style: const TextStyle(color: Colors.orange, fontSize: 12),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            // Responsive button layout
            LayoutBuilder(
              builder: (context, constraints) {
                // For screens wider than 400px, use single row
                if (constraints.maxWidth > 400) {
                  return Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () =>
                              _showEditNotificationDialog(notification),
                          icon: const Icon(Icons.edit, size: 16),
                          label: const Text('Edit'),
                          style: OutlinedButton.styleFrom(
                            side:
                                const BorderSide(color: AppTheme.primaryColor),
                            foregroundColor: AppTheme.primaryColor,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () =>
                              _toggleNotificationStatus(notification),
                          icon: Icon(
                            notification['isActive']
                                ? Icons.visibility_off
                                : Icons.visibility,
                            size: 16,
                          ),
                          label:
                              Text(notification['isActive'] ? 'Hide' : 'Show'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: notification['isActive']
                                ? Colors.orange
                                : Colors.green,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _sendNotification(notification),
                          icon: const Icon(Icons.send, size: 16),
                          label: const Text('Send'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryColor,
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _deleteNotification(notification),
                          icon: const Icon(Icons.delete, size: 16),
                          label: const Text('Delete'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                          ),
                        ),
                      ),
                    ],
                  );
                } else {
                  // For smaller screens, use 2x2 grid
                  return Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () =>
                                  _showEditNotificationDialog(notification),
                              icon: const Icon(Icons.edit, size: 16),
                              label: const Text('Edit'),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(
                                    color: AppTheme.primaryColor),
                                foregroundColor: AppTheme.primaryColor,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () =>
                                  _toggleNotificationStatus(notification),
                              icon: Icon(
                                notification['isActive']
                                    ? Icons.visibility_off
                                    : Icons.visibility,
                                size: 16,
                              ),
                              label: Text(
                                  notification['isActive'] ? 'Hide' : 'Show'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: notification['isActive']
                                    ? Colors.orange
                                    : Colors.green,
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => _sendNotification(notification),
                              icon: const Icon(Icons.send, size: 16),
                              label: const Text('Send'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.primaryColor,
                                foregroundColor: Colors.black,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () =>
                                  _deleteNotification(notification),
                              icon: const Icon(Icons.delete, size: 16),
                              label: const Text('Delete'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red,
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showAddNotificationDialog() {
    _resetForm();
    _isAddingNotification = true;
    _showNotificationDialog();
  }

  void _showEditNotificationDialog(Map<String, dynamic> notification) {
    _editingNotification = notification;
    _isAddingNotification = false;

    _titleController.text = notification['title'];
    _messageController.text = notification['message'];
    _selectedType = notification['type']?.toString() ?? 'announcement';

    _showNotificationDialog();
  }

  void _showNotificationDialog() {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => _NotificationComposerPage(owner: this),
      fullscreenDialog: true,
    ));
  }

  Future<void> _saveNotification() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Simulate API call
      await Future.delayed(const Duration(seconds: 1));

      final notification = {
        'id': _editingNotification?['id'] ??
            DateTime.now().millisecondsSinceEpoch.toString(),
        'title': _titleController.text.trim(),
        'message': _messageController.text.trim(),
        'type': _selectedType,
        'isActive': true,
        'createdAt': DateTime.now(),
        'sentAt': null,
      };

      if (_isAddingNotification) {
        _notifications.add(notification);
      } else {
        final index = _notifications
            .indexWhere((n) => n['id'] == _editingNotification!['id']);
        if (index != -1) {
          _notifications[index] = notification;
        }
      }

      Navigator.pop(context);
      setState(() {});

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isAddingNotification
              ? 'Notification added successfully!'
              : 'Notification updated successfully!'),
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
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _resetForm() {
    _titleController.clear();
    _messageController.clear();
    _editingNotification = null;
    _selectedType = 'announcement';
  }

  void _toggleNotificationStatus(Map<String, dynamic> notification) {
    setState(() {
      notification['isActive'] = !notification['isActive'];
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
            'Notification ${notification['isActive'] ? 'activated' : 'deactivated'} successfully!'),
        backgroundColor: Colors.green,
      ),
    );
  }

  Future<void> _sendNotification(Map<String, dynamic> notification) async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      final deliveredDevices = await PushNotificationService.sendAnnouncement(
        title: notification['title']?.toString() ?? '',
        body: notification['message']?.toString() ?? '',
      );
      if (!mounted) return;
      setState(() => notification['sentAt'] = DateTime.now());
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Push sent to $deliveredDevices devices.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Push could not be sent: $error'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _deleteNotification(Map<String, dynamic> notification) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        backgroundColor: AppTheme.surfaceColor,
        title: const Text(
          'Delete Notification',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'Are you sure you want to delete "${notification['title']}"?',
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
                _notifications
                    .removeWhere((n) => n['id'] == notification['id']);
              });
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Notification deleted successfully!'),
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

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} at ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }

  Color _getTypeColor(String type) {
    switch (type.toLowerCase()) {
      case 'promotion':
        return Colors.orange;
      case 'announcement':
        return Colors.blue;
      case 'order':
        return Colors.green;
      case 'general':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  IconData _getTypeIcon(String type) {
    switch (type.toLowerCase()) {
      case 'promotion':
        return Icons.local_offer;
      case 'announcement':
        return Icons.announcement;
      case 'order':
        return Icons.shopping_bag;
      case 'general':
        return Icons.notifications;
      default:
        return Icons.notifications;
    }
  }
}

class _NotificationComposerPage extends StatefulWidget {
  final _NotificationManagementScreenState owner;
  const _NotificationComposerPage({required this.owner});

  @override
  State<_NotificationComposerPage> createState() =>
      _NotificationComposerPageState();
}

class _NotificationComposerPageState extends State<_NotificationComposerPage> {
  _NotificationManagementScreenState get owner => widget.owner;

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
    final title = owner._titleController.text.trim();
    final message = owner._messageController.text.trim();
    final selectedType = owner._selectedType;
    final typeColor = owner._getTypeColor(selectedType);
    return PopScope(
      canPop: !owner._isLoading,
      child: Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        appBar: AppBar(
          backgroundColor: AppTheme.backgroundColor,
          title: Text(owner._isAddingNotification
              ? 'Create notification'
              : 'Edit notification'),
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
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppTheme.primaryColor.withValues(alpha: .22),
                        AppTheme.surfaceColor,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: AppTheme.primaryColor.withValues(alpha: .22)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: typeColor.withValues(alpha: .18),
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: Icon(owner._getTypeIcon(selectedType),
                                color: typeColor),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('PUSH PREVIEW',
                                    style: TextStyle(
                                        color: Colors.white60,
                                        fontSize: 11,
                                        letterSpacing: 1.1,
                                        fontWeight: FontWeight.w700)),
                                Text(selectedType.toUpperCase(),
                                    style: TextStyle(
                                        color: typeColor,
                                        fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                          const Icon(Icons.more_horiz_rounded,
                              color: Colors.white60),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(title.isEmpty ? 'Your notification title' : title,
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 5),
                      Text(
                        message.isEmpty
                            ? 'Your message will appear here as customers receive the push notification.'
                            : message,
                        style:
                            const TextStyle(color: Colors.white70, height: 1.4),
                      ),
                      const SizedBox(height: 12),
                      const Text('Sasta Bazar · now',
                          style:
                              TextStyle(color: Colors.white54, fontSize: 12)),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const Text('Message details',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                TextFormField(
                  controller: owner._titleController,
                  textCapitalization: TextCapitalization.sentences,
                  maxLength: 100,
                  decoration: const InputDecoration(
                    labelText: 'Notification title',
                    hintText: 'For example: Weekend offer is here',
                    prefixIcon: Icon(Icons.title_rounded),
                  ),
                  onChanged: (_) => owner._refreshEditor(),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter a notification title'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: owner._messageController,
                  textCapitalization: TextCapitalization.sentences,
                  minLines: 4,
                  maxLines: 6,
                  maxLength: 500,
                  decoration: const InputDecoration(
                    labelText: 'Message',
                    hintText: 'Write a short, helpful message for customers',
                    alignLabelWithHint: true,
                    prefixIcon: Padding(
                      padding: EdgeInsets.only(bottom: 64),
                      child: Icon(Icons.notes_rounded),
                    ),
                  ),
                  onChanged: (_) => owner._refreshEditor(),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter a message'
                      : null,
                ),
                const SizedBox(height: 16),
                const Text('Notification type',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: owner._notificationTypes.map((type) {
                    final selected = selectedType == type;
                    return ChoiceChip(
                      label: Text(type[0].toUpperCase() + type.substring(1)),
                      selected: selected,
                      onSelected: (_) => owner
                          ._refreshEditor(() => owner._selectedType = type),
                      selectedColor:
                          AppTheme.primaryColor.withValues(alpha: .2),
                      side: BorderSide(
                          color: selected
                              ? AppTheme.primaryColor
                              : Colors.white24),
                      labelStyle: TextStyle(
                          color:
                              selected ? AppTheme.primaryColor : Colors.white70,
                          fontWeight: FontWeight.w600),
                      avatar: selected
                          ? const Icon(Icons.check_rounded,
                              size: 18, color: AppTheme.primaryColor)
                          : null,
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceColor,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline_rounded,
                          color: AppTheme.primaryColor, size: 20),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Saving creates a draft. Use Send on the notification card to broadcast it to customers who allow marketing notifications.',
                          style: TextStyle(
                              color: Colors.white70, height: 1.4, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: FilledButton.icon(
              onPressed: owner._isLoading ? null : owner._saveNotification,
              icon: owner._isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.save_rounded),
              label: Text(owner._isLoading
                  ? 'Saving…'
                  : owner._isAddingNotification
                      ? 'Save draft'
                      : 'Save changes'),
            ),
          ),
        ),
      ),
    );
  }
}
