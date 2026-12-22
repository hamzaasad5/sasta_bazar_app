import '../../core/routes/app_router.dart';
import '../../core/routes/app_navigation.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_bar_logo_widget.dart';
import '../../core/services/push_notification_service.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _pushNotifications = PushNotificationService.isPushEnabled;
  bool _emailNotifications = true;
  bool _smsNotifications = false;
  bool _orderUpdates =
      PushNotificationService.isPreferenceEnabled('orderUpdates');
  bool _deliveryNotifications =
      PushNotificationService.isPreferenceEnabled('deliveryNotifications');
  bool _promotionalOffers =
      PushNotificationService.isPreferenceEnabled('marketing');
  bool _priceAlerts = false;
  bool _newProducts = PushNotificationService.isPreferenceEnabled('marketing');
  bool _securityAlerts = true;

  Future<void> _setPushNotifications(bool enabled) async {
    try {
      final result = await PushNotificationService.setPushEnabled(enabled);
      if (!mounted) return;
      setState(() => _pushNotifications = result);
      if (enabled && !result) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Allow notifications in your device settings to enable push.'),
          ),
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update push settings: $error')),
      );
    }
  }

  Future<void> _setPushPreference(
      String key, bool value, void Function() applyUpdate) async {
    try {
      await PushNotificationService.setPreference(key, value);
      if (mounted) setState(applyUpdate);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Could not update notification setting: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        toolbarHeight: 100,
        title: const AppBarLogoWidget(),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () =>
              AppNavigation.back(context, fallback: AppRoutesConst.profile),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Notification Settings',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Manage your notification preferences',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 24),

            // General Notifications
            _buildNotificationSection(
              'General Notifications',
              Icons.notifications,
              [
                _buildNotificationTile(
                  'Push Notifications',
                  'Receive notifications on your device',
                  _pushNotifications,
                  (value) {
                    if (value != null) _setPushNotifications(value);
                  },
                ),
                _buildNotificationTile(
                  'Email Notifications',
                  'Receive notifications via email',
                  _emailNotifications,
                  (value) => setState(() => _emailNotifications = value!),
                ),
                _buildNotificationTile(
                  'SMS Notifications',
                  'Receive notifications via SMS',
                  _smsNotifications,
                  (value) => setState(() => _smsNotifications = value!),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Order Notifications
            _buildNotificationSection(
              'Order Notifications',
              Icons.shopping_bag,
              [
                _buildNotificationTile(
                  'Order Updates',
                  'Get notified about order status changes',
                  _orderUpdates,
                  (value) {
                    if (value != null) {
                      _setPushPreference(
                          'orderUpdates', value, () => _orderUpdates = value);
                    }
                  },
                ),
                _buildNotificationTile(
                  'Delivery Notifications',
                  'Get notified when your order is delivered',
                  _deliveryNotifications,
                  (value) {
                    if (value != null) {
                      _setPushPreference('deliveryNotifications', value,
                          () => _deliveryNotifications = value);
                    }
                  },
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Marketing Notifications
            _buildNotificationSection(
              'Marketing Notifications',
              Icons.campaign,
              [
                _buildNotificationTile(
                  'Promotional Offers',
                  'Get notified about special offers and discounts',
                  _promotionalOffers,
                  (value) {
                    if (value != null) {
                      _setPushPreference(
                          'marketing', value, () => _promotionalOffers = value);
                    }
                  },
                ),
                _buildNotificationTile(
                  'New Products',
                  'Get notified about new product arrivals',
                  _newProducts,
                  (value) {
                    if (value != null) {
                      _setPushPreference(
                          'marketing', value, () => _newProducts = value);
                    }
                  },
                ),
                _buildNotificationTile(
                  'Price Alerts',
                  'Get notified when prices drop on your wishlist items',
                  _priceAlerts,
                  (value) => setState(() => _priceAlerts = value!),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Security Notifications
            _buildNotificationSection(
              'Security Notifications',
              Icons.security,
              [
                _buildNotificationTile(
                  'Security Alerts',
                  'Get notified about account security events',
                  _securityAlerts,
                  (value) => setState(() => _securityAlerts = value!),
                ),
                _buildNotificationTile(
                  'Login Notifications',
                  'Get notified about new device logins',
                  _securityAlerts,
                  (value) => setState(() => _securityAlerts = value!),
                ),
              ],
            ),

            const SizedBox(height: 32),

            // Notification Frequency
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.surfaceColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.schedule,
                        color: AppTheme.primaryColor,
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'Notification Frequency',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Choose how often you want to receive notifications',
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildFrequencyOption(
                      'Immediate', 'Get notifications as they happen', true),
                  _buildFrequencyOption(
                      'Daily Digest', 'Receive a summary once per day', false),
                  _buildFrequencyOption('Weekly Summary',
                      'Receive a summary once per week', false),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Quiet Hours
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.surfaceColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.bedtime,
                        color: AppTheme.primaryColor,
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'Quiet Hours',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Set times when you don\'t want to receive notifications',
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'From',
                              style:
                                  TextStyle(color: Colors.grey, fontSize: 14),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.3),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.grey),
                              ),
                              child: const Text(
                                '10:00 PM',
                                style: TextStyle(color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'To',
                              style:
                                  TextStyle(color: Colors.grey, fontSize: 14),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.3),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.grey),
                              ),
                              child: const Text(
                                '8:00 AM',
                                style: TextStyle(color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            // Save Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saveSettings,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Save Settings',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationSection(
      String title, IconData icon, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                color: AppTheme.primaryColor,
                size: 24,
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildNotificationTile(
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool?> onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: AppTheme.primaryColor,
            activeTrackColor: AppTheme.primaryColor.withOpacity(0.3),
          ),
        ],
      ),
    );
  }

  Widget _buildFrequencyOption(String title, String subtitle, bool isSelected) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () {
          // TODO: Implement frequency selection
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isSelected
                ? AppTheme.primaryColor.withOpacity(0.2)
                : Colors.black.withOpacity(0.3),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected
                  ? AppTheme.primaryColor
                  : AppTheme.primaryColor.withOpacity(0.2),
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color:
                            isSelected ? AppTheme.primaryColor : Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: Colors.grey,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              if (isSelected)
                Icon(
                  Icons.check_circle,
                  color: AppTheme.primaryColor,
                  size: 20,
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _saveSettings() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Notification settings saved successfully!'),
        backgroundColor: Colors.green,
      ),
    );
  }
}
