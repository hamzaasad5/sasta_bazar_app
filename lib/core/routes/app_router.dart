import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/providers/auth_provider.dart';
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

class AppRouter {
  static final GoRouter router = GoRouter(
    initialLocation: '/loading',
    redirect: (context, state) {
      try {
        final authProvider = Provider.of<AuthProvider>(context, listen: false);
        final currentPath = state.uri.path;

        print(
            'Router: Redirect check - path: $currentPath, initialized: ${authProvider.isInitialized}');

        // If on loading screen, let it handle the transition
        if (currentPath == '/loading') {
          return null; // Let loading screen handle the transition
        }

        // Wait for auth to initialize
        if (!authProvider.isInitialized) {
          print('Router: Not initialized, redirecting to loading');
          return '/loading'; // Show loading screen while initializing
        }

        final isLoggedIn = authProvider.isLoggedIn;
        final isAdmin = authProvider.isAdmin;

        print(
            'Router: Auth state - isLoggedIn: $isLoggedIn, isAdmin: $isAdmin');

        // If not logged in and trying to access protected routes
        if (!isLoggedIn &&
            !currentPath.startsWith('/login') &&
            !currentPath.startsWith('/register') &&
            currentPath != '/loading') {
          return '/login';
        }

        // If logged in and on login/register page, redirect to appropriate dashboard
        if (isLoggedIn &&
            (currentPath == '/login' ||
                currentPath == '/register' ||
                currentPath == '/')) {
          return isAdmin ? '/admin/dashboard' : '/home';
        }

        // If admin trying to access user routes
        if (isAdmin &&
            !currentPath.startsWith('/admin') &&
            currentPath != '/' &&
            currentPath != '/loading') {
          return '/admin/dashboard';
        }

        // If user trying to access admin routes
        if (!isAdmin && currentPath.startsWith('/admin')) {
          return '/home';
        }

        return null; // No redirect needed
      } catch (e) {
        print('Router redirect error: $e');
        // If there's an error, redirect to loading for safety
        return '/loading';
      }
    },
    routes: [
      // Root route - redirect to home
      GoRoute(
        path: '/',
        redirect: (context, state) => '/home',
      ),

      // Loading route
      GoRoute(
        path: '/loading',
        builder: (context, state) => const LoadingScreen(),
      ),

      // Auth routes
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),

      // User routes
      GoRoute(
        path: '/home',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/product/:id',
        builder: (context, state) {
          final productId = state.pathParameters['id']!;
          return ProductDetailScreen(productId: productId);
        },
      ),
      GoRoute(
        path: '/cart',
        builder: (context, state) => const CartScreen(),
      ),
      GoRoute(
        path: '/checkout',
        builder: (context, state) => const CheckoutScreen(),
      ),
      GoRoute(
        path: '/orders',
        builder: (context, state) => const OrdersScreen(),
      ),
      GoRoute(
        path: '/products',
        builder: (context, state) {
          final initialCategory = state.uri.queryParameters['category'];
          return ProductsScreen(initialCategory: initialCategory);
        },
      ),
      GoRoute(
        path: '/categories',
        builder: (context, state) => const CategoriesScreen(),
      ),
      GoRoute(
        path: '/reels',
        builder: (context, state) => const ReelsScreen(),
      ),
      GoRoute(
        path: '/reels-section',
        builder: (context, state) => const ReelsSectionScreen(),
      ),
      GoRoute(
        path: '/wishlist',
        builder: (context, state) => const WishlistScreen(),
      ),
      GoRoute(
        path: '/about',
        builder: (context, state) => const AboutScreen(),
      ),
      GoRoute(
        path: '/help',
        builder: (context, state) => const HelpSupportScreen(),
      ),
      GoRoute(
        path: '/addresses',
        builder: (context, state) => const ShippingAddressesScreen(),
      ),
      GoRoute(
        path: '/payment-methods',
        builder: (context, state) => const PaymentMethodsScreen(),
      ),
      GoRoute(
        path: '/edit-profile',
        builder: (context, state) => const EditProfileScreen(),
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/search',
        builder: (context, state) => const SearchScreen(),
      ),

      // Admin routes
      GoRoute(
        path: '/admin/dashboard',
        builder: (context, state) => const AdminDashboardScreen(),
      ),
      GoRoute(
        path: '/admin/categories',
        builder: (context, state) => const CategoryManagementScreen(),
      ),
      GoRoute(
        path: '/admin/products',
        builder: (context, state) => const ProductManagementScreen(),
      ),
      GoRoute(
        path: '/admin/orders',
        builder: (context, state) => const OrderManagementScreen(),
      ),
      GoRoute(
        path: '/admin/analytics',
        builder: (context, state) => const AnalyticsScreen(),
      ),
      GoRoute(
        path: '/admin/banners',
        builder: (context, state) => const BannerManagementScreen(),
      ),
      GoRoute(
        path: '/admin/reels',
        builder: (context, state) => const ReelManagementScreen(),
      ),
      GoRoute(
        path: '/admin/notifications',
        builder: (context, state) => const NotificationManagementScreen(),
      ),
    ],
  );
}
