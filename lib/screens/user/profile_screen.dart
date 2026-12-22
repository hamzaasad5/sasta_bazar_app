import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/routes/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/constants/app_links.dart';
import '../../core/providers/cart_provider.dart';
import '../../core/providers/order_provider.dart';
import '../../core/providers/wishlist_provider.dart';
import '../../core/providers/review_provider.dart';
import '../../core/widgets/app_bar_logo_widget.dart';
import '../../core/widgets/app_bottom_nav.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final authProvider = context.read<AuthProvider>();
      final orderProvider = context.read<OrderProvider>();
      final wishlistProvider = context.read<WishlistProvider>();
      final reviewProvider = context.read<ReviewProvider>();
      final user = authProvider.currentUser;

      if (user != null) {
        orderProvider.loadUserOrders(user.uid);
        wishlistProvider.loadWishlist();
        reviewProvider.loadUserReviews(user.uid);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        toolbarHeight: 70,
        title: const AppBarLogoWidget(),
        automaticallyImplyLeading: false,
      ),
      body: Consumer<AuthProvider>(
        builder: (context, authProvider, _) {
          final user = authProvider.currentUser;

          if (user == null) {
            return _buildLoginPrompt();
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              children: [
                // 🌟 Profile Header
                _buildProfileHeader(user),

                const SizedBox(height: 20),

                // 📊 Profile Stats
                _buildStatsCard(context),

                const SizedBox(height: 20),

                // 📁 Menu List
                _buildMenuCard(context),

                const SizedBox(height: 24),

                // 🚪 Logout
                _buildLogoutButton(context, authProvider),

                const SizedBox(height: 40),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 4),
    );
  }

  // ------------------ UI COMPONENTS ------------------ //

  Widget _buildProfileHeader(dynamic user) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppTheme.surfaceColor.withOpacity(0.9), Colors.black],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        children: [
          // Profile Image
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppTheme.primaryColor, width: 2),
              image: user.photoURL != null
                  ? DecorationImage(
                      image: NetworkImage(user.photoURL!),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            child: user.photoURL == null
                ? Icon(Icons.person, size: 50, color: AppTheme.primaryColor)
                : null,
          ),

          const SizedBox(height: 14),

          Text(
            user.displayName ?? user.email?.split('@')[0] ?? 'User',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 4),

          Text(
            user.email ?? '',
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 14,
            ),
          ),

          const SizedBox(height: 16),

          ElevatedButton.icon(
            onPressed: () => context.push(AppRoutesConst.editProfile),
            icon: const Icon(Icons.edit, size: 16, color: Colors.black),
            label: const Text(
              'Edit Profile',
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.bold,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor.withOpacity(0.9),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white10),
      ),
      child: Consumer3<OrderProvider, WishlistProvider, ReviewProvider>(
        builder: (context, orders, wishlist, reviews, _) {
          final user = context.read<AuthProvider>().currentUser;
          final reviewCount =
              user != null ? reviews.getUserReviewCount(user.uid) : 0;

          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem('Orders', orders.userOrders.length.toString()),
              _buildStatItem(
                  'Wishlist', wishlist.wishlistItems.length.toString()),
              _buildStatItem('Reviews', reviewCount.toString()),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStatItem(String title, String value) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            color: AppTheme.primaryColor,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          title,
          style: const TextStyle(color: Colors.grey, fontSize: 13),
        ),
      ],
    );
  }

  Widget _buildMenuCard(BuildContext context) {
    final items = [
      {
        'icon': Icons.shopping_bag_outlined,
        'title': 'My Orders',
        'route': '/orders'
      },
      {
        'icon': Icons.favorite_border,
        'title': 'Wishlist',
        'route': '/wishlist'
      },
      {
        'icon': Icons.location_on_outlined,
        'title': 'Addresses',
        'route': '/addresses'
      },
      {
        'icon': Icons.payment_outlined,
        'title': 'Payment Methods',
        'route': '/payment-methods'
      },
      {'icon': Icons.help_outline, 'title': 'Help & Support', 'route': '/help'},
      {'icon': Icons.info_outline, 'title': 'About', 'route': '/about'},
      {
        'icon': Icons.privacy_tip_outlined,
        'title': 'Privacy Policy',
        'url': AppLinks.privacyPolicy,
      },
      {
        'icon': Icons.security_outlined,
        'title': 'Privacy & Security',
        'route': AppRoutesConst.privacy,
      },
    ];

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor.withOpacity(0.9),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        children: items.map((item) {
          return Column(
            children: [
              ListTile(
                leading: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(item['icon'] as IconData,
                      color: AppTheme.primaryColor, size: 22),
                ),
                title: Text(
                  item['title'] as String,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                trailing: const Icon(Icons.arrow_forward_ios,
                    color: Colors.grey, size: 14),
                onTap: () {
                  final url = item['url'];
                  if (url is String) {
                    _openExternalLink(context, url);
                  } else {
                    context.push(item['route'] as String);
                  }
                },
              ),
              if (item != items.last)
                Divider(color: Colors.grey[800], indent: 70, height: 1),
            ],
          );
        }).toList(),
      ),
    );
  }

  Future<void> _openExternalLink(BuildContext context, String value) async {
    try {
      final opened = await launchUrl(Uri.parse(value),
          mode: LaunchMode.externalApplication);
      if (!opened && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open the Privacy Policy.')),
        );
      }
    } catch (error) {
      debugPrint('Could not open profile link: $error');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open the Privacy Policy.')),
        );
      }
    }
  }

  Widget _buildLogoutButton(BuildContext context, AuthProvider authProvider) {
    return InkWell(
      onTap: () => _showLogoutDialog(context, authProvider),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          Icon(Icons.logout, color: Colors.redAccent),
          SizedBox(width: 8),
          Text(
            'Logout',
            style: TextStyle(
              color: Colors.redAccent,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginPrompt() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          Icon(Icons.person_outline, size: 80, color: Colors.grey),
          SizedBox(height: 16),
          Text('Please login to view your profile',
              style: TextStyle(color: Colors.grey, fontSize: 18)),
        ],
      ),
    );
  }

  void _showLogoutDialog(BuildContext context, AuthProvider authProvider) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        backgroundColor: AppTheme.surfaceColor,
        title: const Text('Logout', style: TextStyle(color: Colors.white)),
        content: const Text(
          'Are you sure you want to logout?',
          style: TextStyle(color: Colors.grey),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              final wishlistProvider = context.read<WishlistProvider>();
              final cartProvider = context.read<CartProvider>();
              final didSignOut = await authProvider.logout();
              if (didSignOut) {
                await wishlistProvider.clearWishlist();
                cartProvider.clear();
              } else if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(authProvider.error ??
                        'Could not log out. Please try again.')));
              }
            },
            child:
                const Text('Logout', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
  }
}

// class ProfileScreen extends StatefulWidget {
//   const ProfileScreen({Key? key}) : super(key: key);
//
//   @override
//   State<ProfileScreen> createState() => _ProfileScreenState();
// }
//
// class _ProfileScreenState extends State<ProfileScreen> {
//   @override
//   void initState() {
//     super.initState();
//     // Load user orders and wishlist when the profile screen is displayed
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       final authProvider = Provider.of<AuthProvider>(context, listen: false);
//       final orderProvider = Provider.of<OrderProvider>(context, listen: false);
//       final wishlistProvider =
//           Provider.of<WishlistProvider>(context, listen: false);
//       final reviewProvider =
//           Provider.of<ReviewProvider>(context, listen: false);
//       final user = authProvider.currentUser;
//
//       if (user != null) {
//         orderProvider.loadUserOrders(user.uid);
//         wishlistProvider.loadWishlist();
//         reviewProvider.loadUserReviews(user.uid);
//       }
//     });
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: AppTheme.backgroundColor,
//       appBar: AppBar(
//         backgroundColor: AppTheme.backgroundColor,
//         elevation: 0,
//         toolbarHeight: 100, // Increased height to accommodate larger logo
//         title: const AppBarLogoWidget(),
//         leading: IconButton(
//           icon: const Icon(Icons.arrow_back, color: Colors.white),
//           onPressed: () => context.go('/home'),
//         ),
//       ),
//       body: Consumer<AuthProvider>(
//         builder: (context, authProvider, child) {
//           final user = authProvider.currentUser;
//
//           if (user == null) {
//             return const Center(
//               child: Column(
//                 mainAxisAlignment: MainAxisAlignment.center,
//                 children: [
//                   Icon(
//                     Icons.person_outline,
//                     size: 80,
//                     color: Colors.grey,
//                   ),
//                   SizedBox(height: 16),
//                   Text(
//                     'Please login to view your profile',
//                     style: TextStyle(color: Colors.grey, fontSize: 18),
//                   ),
//                   SizedBox(height: 16),
//                   Text(
//                     'You need to be logged in to access your profile',
//                     style: TextStyle(color: Colors.grey, fontSize: 14),
//                     textAlign: TextAlign.center,
//                   ),
//                 ],
//               ),
//             );
//           }
//
//           return SingleChildScrollView(
//             padding: const EdgeInsets.all(16),
//             child: Column(
//               children: [
//                 // Profile Header
//                 Container(
//                   padding: const EdgeInsets.all(24),
//                   decoration: BoxDecoration(
//                     color: AppTheme.surfaceColor,
//                     borderRadius: BorderRadius.circular(16),
//                   ),
//                   child: Column(
//                     children: [
//                       // Profile Picture
//                       Container(
//                         width: 100,
//                         height: 100,
//                         decoration: BoxDecoration(
//                           color: AppTheme.primaryColor,
//                           shape: BoxShape.circle,
//                         ),
//                         child: const Icon(
//                           Icons.person,
//                           size: 50,
//                           color: Colors.black,
//                         ),
//                       ),
//                       const SizedBox(height: 16),
//
//                       // User Name
//                       Text(
//                         user.displayName ?? user.email?.split('@')[0] ?? 'User',
//                         style: const TextStyle(
//                           color: Colors.white,
//                           fontSize: 24,
//                           fontWeight: FontWeight.bold,
//                         ),
//                       ),
//                       const SizedBox(height: 8),
//
//                       // User Email
//                       Text(
//                         user.email ?? 'No email',
//                         style: const TextStyle(
//                           color: Colors.grey,
//                           fontSize: 16,
//                         ),
//                       ),
//                       const SizedBox(height: 16),
//
//                       // Edit Profile Button
//                       SizedBox(
//                         width: double.infinity,
//                         child: ElevatedButton(
//                           onPressed: () => context.go('/edit-profile'),
//                           style: ElevatedButton.styleFrom(
//                             backgroundColor: AppTheme.primaryColor,
//                             foregroundColor: Colors.black,
//                             padding: const EdgeInsets.symmetric(vertical: 12),
//                             shape: RoundedRectangleBorder(
//                               borderRadius: BorderRadius.circular(8),
//                             ),
//                           ),
//                           child: const Text(
//                             'Edit Profile',
//                             style: TextStyle(
//                                 fontSize: 16, fontWeight: FontWeight.bold),
//                           ),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//
//                 const SizedBox(height: 24),
//
//                 // Profile Stats
//                 Container(
//                   padding: const EdgeInsets.all(20),
//                   decoration: BoxDecoration(
//                     color: AppTheme.surfaceColor,
//                     borderRadius: BorderRadius.circular(16),
//                   ),
//                   child: Consumer<OrderProvider>(
//                     builder: (context, orderProvider, _) {
//                       return Consumer<WishlistProvider>(
//                         builder: (context, wishlistProvider, _) {
//                           return Consumer<ReviewProvider>(
//                             builder: (context, reviewProvider, _) {
//                               final user = Provider.of<AuthProvider>(context,
//                                       listen: false)
//                                   .currentUser;
//                               final reviewCount = user != null
//                                   ? reviewProvider.getUserReviewCount(user.uid)
//                                   : 0;
//
//                               return Row(
//                                 mainAxisAlignment:
//                                     MainAxisAlignment.spaceAround,
//                                 children: [
//                                   _buildStatItem('Orders',
//                                       '${orderProvider.userOrders.length}'),
//                                   _buildStatItem('Wishlist',
//                                       '${wishlistProvider.wishlistItems.length}'),
//                                   _buildStatItem('Reviews', '$reviewCount'),
//                                 ],
//                               );
//                             },
//                           );
//                         },
//                       );
//                     },
//                   ),
//                 ),
//
//                 const SizedBox(height: 24),
//
//                 // Menu Items
//                 Container(
//                   decoration: BoxDecoration(
//                     color: AppTheme.surfaceColor,
//                     borderRadius: BorderRadius.circular(16),
//                   ),
//                   child: Column(
//                     children: [
//                       _buildMenuItem(
//                         icon: Icons.shopping_bag_outlined,
//                         title: 'My Orders',
//                         subtitle: 'View your order history',
//                         onTap: () => context.go('/orders'),
//                       ),
//                       _buildDivider(),
//                       _buildMenuItem(
//                         icon: Icons.favorite_border,
//                         title: 'Wishlist',
//                         subtitle: 'Your saved items',
//                         onTap: () => context.go('/wishlist'),
//                       ),
//                       _buildDivider(),
//                       _buildMenuItem(
//                         icon: Icons.location_on_outlined,
//                         title: 'Shipping Addresses',
//                         subtitle: 'Manage your addresses',
//                         onTap: () => context.go('/addresses'),
//                       ),
//                       _buildDivider(),
//                       _buildMenuItem(
//                         icon: Icons.payment_outlined,
//                         title: 'Payment Methods',
//                         subtitle: 'Manage your payment options',
//                         onTap: () => context.go('/payment-methods'),
//                       ),
//                       _buildDivider(),
//                       _buildMenuItem(
//                         icon: Icons.help_outline,
//                         title: 'Help & Support',
//                         subtitle: 'Get help and contact support',
//                         onTap: () => context.go('/help'),
//                       ),
//                       _buildDivider(),
//                       _buildMenuItem(
//                         icon: Icons.info_outline,
//                         title: 'About',
//                         subtitle: 'App version and information',
//                         onTap: () => context.go('/about'),
//                       ),
//                     ],
//                   ),
//                 ),
//
//                 const SizedBox(height: 24),
//
//                 // Logout Button
//                 SizedBox(
//                   width: double.infinity,
//                   child: ElevatedButton(
//                     onPressed: () {
//                       _showLogoutDialog(context, authProvider);
//                     },
//                     style: ElevatedButton.styleFrom(
//                       backgroundColor: Colors.red,
//                       foregroundColor: Colors.white,
//                       padding: const EdgeInsets.symmetric(vertical: 16),
//                       shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(12),
//                       ),
//                     ),
//                     child: const Text(
//                       'Logout',
//                       style:
//                           TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
//                     ),
//                   ),
//                 ),
//
//                 const SizedBox(height: 32),
//               ],
//             ),
//           );
//         },
//       ),
//       bottomNavigationBar: const AppBottomNav(currentIndex: 4),
//     );
//   }
//
//   Widget _buildStatItem(String label, String value) {
//     return Column(
//       children: [
//         Text(
//           value,
//           style: const TextStyle(
//             color: AppTheme.primaryColor,
//             fontSize: 24,
//             fontWeight: FontWeight.bold,
//           ),
//         ),
//         const SizedBox(height: 4),
//         Text(
//           label,
//           style: const TextStyle(
//             color: Colors.grey,
//             fontSize: 14,
//           ),
//         ),
//       ],
//     );
//   }
//
//   Widget _buildMenuItem({
//     required IconData icon,
//     required String title,
//     required String subtitle,
//     required VoidCallback onTap,
//   }) {
//     return ListTile(
//       leading: Container(
//         width: 40,
//         height: 40,
//         decoration: BoxDecoration(
//           color: AppTheme.primaryColor.withValues(alpha: 0.2),
//           borderRadius: BorderRadius.circular(8),
//         ),
//         child: Icon(
//           icon,
//           color: AppTheme.primaryColor,
//           size: 20,
//         ),
//       ),
//       title: Text(
//         title,
//         style: const TextStyle(
//           color: Colors.white,
//           fontSize: 16,
//           fontWeight: FontWeight.w500,
//         ),
//       ),
//       subtitle: Text(
//         subtitle,
//         style: const TextStyle(
//           color: Colors.grey,
//           fontSize: 12,
//         ),
//       ),
//       trailing: const Icon(
//         Icons.arrow_forward_ios,
//         color: Colors.grey,
//         size: 16,
//       ),
//       onTap: onTap,
//     );
//   }
//
//   Widget _buildDivider() {
//     return Divider(
//       color: Colors.grey[800],
//       height: 1,
//       indent: 56,
//     );
//   }
//
//   void _showLogoutDialog(BuildContext context, AuthProvider authProvider) {
//     showDialog(
//       context: context,
//       builder: (context) => AlertDialog(
//         backgroundColor: AppTheme.surfaceColor,
//         title: const Text(
//           'Logout',
//           style: TextStyle(color: Colors.white),
//         ),
//         content: const Text(
//           'Are you sure you want to logout?',
//           style: TextStyle(color: Colors.grey),
//         ),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(context),
//             child: const Text(
//               'Cancel',
//               style: TextStyle(color: Colors.grey),
//             ),
//           ),
//           TextButton(
//             onPressed: () async {
//               Navigator.pop(context);
//               await authProvider.logout();
//               if (context.mounted) {
//                 context.go(AppRoutesConst.login);
//               }
//             },
//             child: const Text(
//               'Logout',
//               style: TextStyle(color: Colors.red),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
