import 'package:go_router/go_router.dart';
import 'app_navigation.dart';
import '../../screens/user/notifications_screen.dart';
import '../../screens/user/privacy_security_screen.dart';
import '../../core/providers/auth_provider.dart';
import '../../screens/admin/settings_management_screen.dart';
import '../../screens/common/loading_screen.dart';
import '../../screens/auth/login_screen.dart';
import '../../screens/auth/register_screen.dart';
import '../../screens/user/home_screen.dart';
import '../../screens/user/product_detail_screen.dart';
import '../../screens/user/cart_screen.dart';
import '../../screens/user/checkout_screen.dart';
import '../../screens/user/orders_screen.dart';
import '../../screens/user/wishlist_screen.dart';
import '../../screens/user/about_screen.dart';
import '../../screens/user/help_support_screen.dart';
import '../../screens/user/products_screen.dart';
import '../../screens/user/categories_screen.dart';
import '../../screens/user/reels_screen.dart';
import '../../screens/user/reels_section_screen.dart';
import '../../screens/user/shipping_addresses_screen.dart';
import '../../screens/user/payment_methods_screen.dart';
import '../../screens/user/edit_profile_screen.dart';
import '../../screens/user/profile_screen.dart';
import '../../screens/user/search_screen.dart';
import '../../screens/admin/admin_dashboard_screen.dart';
import '../../screens/admin/product_management_screen.dart';
import '../../screens/admin/order_management_screen.dart';
import '../../screens/admin/analytics_screen.dart';
import '../../screens/admin/banner_management_screen.dart';
import '../../screens/admin/reel_management_screen.dart';
import '../../screens/admin/notification_management_screen.dart';
import '../../screens/admin/category_management_screen.dart';

/// Centralized route constants
class AppRoutesConst {
  AppRoutesConst._();

  // Loading & Root
  static const String splash = '/';
  static const String loading = '/loading';

  // Auth
  static const String login = '/login';
  static const String register = '/register';

  // User
  static const String home = '/home';
  static const String productDetail = '/product/:id';
  static const String cart = '/cart';
  static const String checkout = '/checkout';
  static const String orders = '/orders';
  static const String products = '/products';
  static const String categories = '/categories';
  static const String reels = '/reels';
  static const String reelsSection = '/reels-section';
  static const String wishlist = '/wishlist';
  static const String about = '/about';
  static const String help = '/help';
  static const String addresses = '/addresses';
  static const String paymentMethods = '/payment-methods';
  static const String editProfile = '/edit-profile';
  static const String profile = '/profile';
  static const String search = '/search';
  static const String notifications = '/notifications';
  static const String privacy = '/privacy-security';

  // Admin
  static const String adminDashboard = '/admin/dashboard';
  static const String adminCategories = '/admin/categories';
  static const String adminProducts = '/admin/products';
  static const String adminOrders = '/admin/orders';
  static const String adminAnalytics = '/admin/analytics';
  static const String adminBanners = '/admin/banners';
  static const String adminReels = '/admin/reels';
  static const String adminNotifications = '/admin/notifications';
  static const String adminSettings = '/admin/settings';
}

/// AppRouter using GoRouter
class AppRouter {
  static GoRouter create(AuthProvider auth, {List<RouteBase>? routes}) =>
      GoRouter(
        initialLocation: AppRoutesConst.loading,
        refreshListenable: auth,
        redirect: (context, state) {
          final path = state.uri.path;
          if (!auth.isInitialized) {
            return path == AppRoutesConst.loading
                ? null
                : AppRoutesConst.loading;
          }
          // The splash handles its brief animation before navigating.
          if (path == AppRoutesConst.loading) return null;
          final isAuthPage =
              path == AppRoutesConst.login || path == AppRoutesConst.register;
          if (!auth.isLoggedIn) return isAuthPage ? null : AppRoutesConst.login;
          if (isAuthPage || path == AppRoutesConst.splash) {
            return auth.isAdmin
                ? AppRoutesConst.adminDashboard
                : AppRoutesConst.home;
          }
          if (auth.isAdmin && !path.startsWith('/admin')) {
            return AppRoutesConst.adminDashboard;
          }
          if (!auth.isAdmin && path.startsWith('/admin')) {
            return AppRoutesConst.home;
          }
          return null;
        },
        routes: routes ?? _routes,
      );

  static final List<RouteBase> _routes = [
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) =>
          ShopTabScope(shell: shell, child: shell),
      branches: [
        StatefulShellBranch(routes: [
          GoRoute(
            path: AppRoutesConst.home,
            builder: (context, state) => const HomeScreen(),
          )
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: AppRoutesConst.products,
            builder: (context, state) {
              final initialCategory = state.uri.queryParameters['category'];
              return ProductsScreen(initialCategory: initialCategory);
            },
          )
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: AppRoutesConst.reelsSection,
            builder: (context, state) => const ReelsSectionScreen(),
          )
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: AppRoutesConst.cart,
            builder: (context, state) => const CartScreen(),
          )
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: AppRoutesConst.profile,
            builder: (context, state) => const ProfileScreen(),
          )
        ])
      ],
    ),
    GoRoute(
        path: AppRoutesConst.notifications,
        builder: (_, __) => const NotificationsScreen()),
    GoRoute(
        path: AppRoutesConst.privacy,
        builder: (_, __) => const PrivacySecurityScreen()),
    // Root route
    GoRoute(
      path: AppRoutesConst.splash,
      redirect: (context, state) => AppRoutesConst.home,
    ),

    // Loading
    GoRoute(
      path: AppRoutesConst.loading,
      builder: (context, state) => const LoadingScreen(),
    ),

    // Auth
    GoRoute(
      path: AppRoutesConst.login,
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: AppRoutesConst.register,
      builder: (context, state) => const RegisterScreen(),
    ),

    // User routes

    GoRoute(
      path: AppRoutesConst.productDetail,
      builder: (context, state) {
        final productId = state.pathParameters['id']!;
        return ProductDetailScreen(productId: productId);
      },
    ),

    GoRoute(
      path: AppRoutesConst.checkout,
      builder: (context, state) => const CheckoutScreen(),
    ),
    GoRoute(
      path: AppRoutesConst.orders,
      builder: (context, state) => const OrdersScreen(),
    ),

    GoRoute(
      path: AppRoutesConst.categories,
      builder: (context, state) => const CategoriesScreen(),
    ),
    GoRoute(
      path: AppRoutesConst.reels,
      builder: (context, state) => const ReelsScreen(),
    ),

    GoRoute(
      path: AppRoutesConst.wishlist,
      builder: (context, state) => const WishlistScreen(),
    ),
    GoRoute(
      path: AppRoutesConst.about,
      builder: (context, state) => const AboutScreen(),
    ),
    GoRoute(
      path: AppRoutesConst.help,
      builder: (context, state) => const HelpSupportScreen(),
    ),
    GoRoute(
      path: AppRoutesConst.addresses,
      builder: (context, state) => const ShippingAddressesScreen(),
    ),
    GoRoute(
      path: AppRoutesConst.paymentMethods,
      builder: (context, state) => const PaymentMethodsScreen(),
    ),
    GoRoute(
      path: AppRoutesConst.editProfile,
      builder: (context, state) => const EditProfileScreen(),
    ),

    GoRoute(
      path: AppRoutesConst.search,
      builder: (context, state) => const SearchScreen(),
    ),

    // Admin routes
    GoRoute(
      path: AppRoutesConst.adminDashboard,
      builder: (context, state) => const AdminDashboardScreen(),
    ),
    GoRoute(
      path: AppRoutesConst.adminCategories,
      builder: (context, state) => const CategoryManagementScreen(),
    ),
    GoRoute(
      path: AppRoutesConst.adminProducts,
      builder: (context, state) => const ProductManagementScreen(),
    ),
    GoRoute(
      path: AppRoutesConst.adminOrders,
      builder: (context, state) => const OrderManagementScreen(),
    ),
    GoRoute(
      path: AppRoutesConst.adminAnalytics,
      builder: (context, state) => const AnalyticsScreen(),
    ),
    GoRoute(
      path: AppRoutesConst.adminBanners,
      builder: (context, state) => const BannerManagementScreen(),
    ),
    GoRoute(
      path: AppRoutesConst.adminReels,
      builder: (context, state) => const ReelManagementScreen(),
    ),
    GoRoute(
      path: AppRoutesConst.adminNotifications,
      builder: (context, state) => const NotificationManagementScreen(),
    ),
    GoRoute(
      path: AppRoutesConst.adminSettings,
      builder: (context, state) => const SettingsManagementScreen(),
    ),
  ];
}
