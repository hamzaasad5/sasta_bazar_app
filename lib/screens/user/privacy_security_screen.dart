import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/providers/auth_provider.dart';
import '../../core/providers/cart_provider.dart';
import '../../core/providers/wishlist_provider.dart';
import '../../core/constants/app_links.dart';
import '../../core/routes/app_navigation.dart';
import '../../core/routes/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_bar_logo_widget.dart';

class PrivacySecurityScreen extends StatefulWidget {
  const PrivacySecurityScreen({super.key});

  @override
  State<PrivacySecurityScreen> createState() => _PrivacySecurityScreenState();
}

class _PrivacySecurityScreenState extends State<PrivacySecurityScreen> {
  static const _analyticsPreferenceKey = 'analytics_collection_enabled';

  bool _analyticsEnabled = false;
  bool _analyticsLoading = true;
  bool _deletingAccount = false;

  @override
  void initState() {
    super.initState();
    _loadAnalyticsPreference();
  }

  Future<void> _loadAnalyticsPreference() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final enabled = preferences.getBool(_analyticsPreferenceKey) ?? false;
      await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(enabled);
      if (!mounted) return;
      setState(() {
        _analyticsEnabled = enabled;
        _analyticsLoading = false;
      });
    } catch (error) {
      debugPrint('Could not load analytics preference: $error');
      if (mounted) setState(() => _analyticsLoading = false);
    }
  }

  Future<void> _setAnalyticsEnabled(bool enabled) async {
    setState(() => _analyticsLoading = true);
    try {
      await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(enabled);
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool(_analyticsPreferenceKey, enabled);
      if (!mounted) return;
      setState(() => _analyticsEnabled = enabled);
      _showMessage(
          enabled ? 'Usage analytics enabled.' : 'Usage analytics turned off.');
    } catch (error) {
      debugPrint('Could not update analytics preference: $error');
      if (mounted) _showMessage('Could not update this setting. Try again.');
    } finally {
      if (mounted) setState(() => _analyticsLoading = false);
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
        toolbarHeight: 92,
        title: const AppBarLogoWidget(),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back),
          onPressed: () =>
              AppNavigation.back(context, fallback: AppRoutesConst.profile),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
          children: [
            const Text('Privacy & security',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text('Control how Sasta Bazar uses your information.',
                style: TextStyle(color: Colors.grey.shade400, fontSize: 15)),
            const SizedBox(height: 22),
            _section(
              icon: Icons.insights_outlined,
              title: 'Usage analytics',
              children: [
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Share app usage analytics',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w600)),
                  subtitle: const Text(
                      'Optional Firebase Analytics data helps us understand app use. You can turn it off at any time.',
                      style: TextStyle(color: Colors.white70, height: 1.4)),
                  value: _analyticsEnabled,
                  onChanged: _analyticsLoading ? null : _setAnalyticsEnabled,
                  activeThumbColor: AppTheme.primaryColor,
                  secondary: const Icon(Icons.analytics_outlined,
                      color: AppTheme.primaryColor),
                ),
                if (_analyticsLoading)
                  const LinearProgressIndicator(minHeight: 2),
              ],
            ),
            const SizedBox(height: 14),
            _section(
              icon: Icons.description_outlined,
              title: 'Your information',
              children: [
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Text(
                      'Order details are kept as needed to fulfill orders and handle support. If you delete your account, saved addresses, reviews, and notification tokens are removed; retained order history is de-identified.',
                      style: TextStyle(color: Colors.white70, height: 1.45)),
                ),
                _actionTile(
                  icon: Icons.policy_outlined,
                  title: 'Privacy policy',
                  subtitle: 'See what data is collected and why',
                  onTap: () => _openUrl(AppLinks.privacyPolicy),
                ),
                _actionTile(
                  icon: Icons.open_in_new,
                  title: 'Request account deletion online',
                  subtitle: 'Open the Sasta Bazar deletion request page',
                  onTap: () => _openUrl(AppLinks.accountDeletion),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _section(
              icon: Icons.manage_accounts_outlined,
              title: 'Account',
              children: [
                _actionTile(
                  icon: Icons.delete_outline,
                  title: 'Delete account',
                  subtitle: 'Permanently remove your account and personal data',
                  destructive: true,
                  onTap: _confirmDeleteAccount,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _section({
    required IconData icon,
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, color: AppTheme.primaryColor),
          const SizedBox(width: 10),
          Text(title,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 14),
        ...children,
      ]),
    );
  }

  Widget _actionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool destructive = false,
  }) {
    final color = destructive ? Colors.redAccent : AppTheme.primaryColor;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: color),
      title: Text(title,
          style: TextStyle(
              color: destructive ? Colors.redAccent : Colors.white,
              fontWeight: FontWeight.w600)),
      subtitle: Text(subtitle, style: const TextStyle(color: Colors.white60)),
      trailing: const Icon(Icons.chevron_right, color: Colors.white54),
      onTap: onTap,
    );
  }

  Future<void> _openUrl(String value) async {
    try {
      final opened = await launchUrl(Uri.parse(value),
          mode: LaunchMode.externalApplication);
      if (!opened && mounted) _showMessage('Could not open this page.');
    } catch (error) {
      debugPrint('Could not open privacy page: $error');
      if (mounted) _showMessage('Could not open this page.');
    }
  }

  Future<void> _confirmDeleteAccount() async {
    if (_deletingAccount) return;
    final passwordController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        backgroundColor: AppTheme.surfaceColor,
        title: const Text('Delete your account?',
            style: TextStyle(color: Colors.white)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text(
              'This permanently deletes your account, saved addresses, reviews, and notification tokens. Order history kept for store records will have your personal details removed.',
              style: TextStyle(color: Colors.white70, height: 1.4)),
          const SizedBox(height: 16),
          TextField(
            controller: passwordController,
            obscureText: true,
            autofocus: true,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
                labelText: 'Confirm with your password',
                border: OutlineInputBorder()),
          ),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel')),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Delete permanently')),
        ],
      ),
    );
    final password = passwordController.text;
    passwordController.dispose();
    if (!mounted || confirmed != true) return;
    if (password.isEmpty) {
      _showMessage('Enter your password to confirm deletion.');
      return;
    }

    setState(() => _deletingAccount = true);
    final authProvider = context.read<AuthProvider>();
    final wishlistProvider = context.read<WishlistProvider>();
    final cartProvider = context.read<CartProvider>();
    try {
      final error = await authProvider.deleteAccount(password);
      if (!mounted) return;
      if (error != null) {
        _showMessage(error);
        return;
      }
      await wishlistProvider.clearWishlist();
      if (!mounted) return;
      cartProvider.clear();
      context.go(AppRoutesConst.login);
    } catch (error) {
      debugPrint('Account deletion failed: $error');
      if (mounted) {
        _showMessage(
            'Account deletion could not be completed. Please try again or email support.');
      }
    } finally {
      if (mounted) setState(() => _deletingAccount = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}
