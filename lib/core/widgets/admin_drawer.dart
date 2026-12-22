import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../screens/admin/admin_dashboard_screen.dart';
import '../providers/auth_provider.dart';
import '../routes/app_router.dart';
import '../theme/app_theme.dart';

class AdminDrawer extends StatelessWidget {
  const AdminDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: AppTheme.surfaceColor,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          const DrawerHeader(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppTheme.primaryColor, Colors.orange],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.admin_panel_settings, color: Colors.white, size: 48),
                SizedBox(height: 8),
                Text(
                  'Admin Menu',
                  style: TextStyle(color: Colors.white, fontSize: 20),
                ),
              ],
            ),
          ),

          // ===== Profile Section =====
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Consumer<AuthProvider>(
              builder: (context, authProvider, child) {
                final user = authProvider.currentUser;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryColor.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.person,
                              color: AppTheme.primaryColor, size: 24),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Current Email',
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                user?.email ?? 'admin@demo.com',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => _showProfileDialog(context),
                          icon: const Icon(Icons.edit, color: Colors.white),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),

          const Divider(color: Colors.white54),

          _buildDrawerItem(
            context,
            icon: Icons.dashboard,
            title: 'Dashboard',
            onTap: () {},
          ),
          _buildDrawerItem(
            context,
            icon: Icons.shopping_bag,
            title: 'Manage Orders',
            onTap: () => context.push(AppRoutesConst.adminOrders),
          ),
          _buildDrawerItem(
            context,
            icon: Icons.inventory,
            title: 'Add Products',
            onTap: () => context.push(AppRoutesConst.adminProducts),
          ),
          _buildDrawerItem(
            context,
            icon: Icons.analytics,
            title: 'Analytics',
            onTap: () => context.push(AppRoutesConst.adminAnalytics),
          ),
          _buildDrawerItem(
            context,
            icon: Icons.image,
            title: 'Banners',
            onTap: () => context.push(AppRoutesConst.adminBanners),
          ),
          _buildDrawerItem(
            context,
            icon: Icons.video_library,
            title: 'Reels',
            onTap: () => context.push(AppRoutesConst.adminReels),
          ),
          _buildDrawerItem(
            context,
            icon: Icons.notifications,
            title: 'Notifications',
            onTap: () => context.push(AppRoutesConst.adminNotifications),
          ),
          _buildDrawerItem(
            context,
            icon: Icons.category_outlined,
            title: 'Categories',
            onTap: () => context.push(AppRoutesConst.adminCategories),
          ),
          _buildDrawerItem(
            context,
            icon: Icons.settings,
            title: 'Settings',
            onTap: () => context.push(AppRoutesConst.adminSettings),
          ),
          const Divider(color: Colors.white54), // Divider before logout
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.white),
            title: const Text(
              'Logout',
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
            onTap: () async {
              final authProvider = context.read<AuthProvider>();
              Navigator.pop(context); // Close drawer first
              final didSignOut = await authProvider.logout();
              if (!didSignOut && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(authProvider.error ??
                        'Could not log out. Please try again.')));
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDrawerItem(BuildContext context,
      {required IconData icon,
      required String title,
      required VoidCallback onTap}) {
    return ListTile(
      leading: Icon(icon, color: Colors.white),
      title: Text(
        title,
        style: const TextStyle(color: Colors.white, fontSize: 16),
      ),
      onTap: () {
        Navigator.pop(context);
        onTap();
      },
    );
  }
}

void _showProfileDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (context) => const ProfileEditDialog(),
  );
}
