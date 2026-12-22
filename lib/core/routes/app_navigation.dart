import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'app_router.dart';

class AppNavigation {
  static const tabPaths = [
    AppRoutesConst.home,
    AppRoutesConst.products,
    AppRoutesConst.reelsSection,
    AppRoutesConst.cart,
    AppRoutesConst.profile
  ];

  static void back(BuildContext context,
      {String fallback = AppRoutesConst.home}) {
    final router = GoRouter.of(context);
    if (router.canPop()) {
      router.pop();
    } else {
      router.go(fallback);
    }
  }

  static String parentFor(String path) {
    if (path.startsWith('/admin/')) return AppRoutesConst.adminDashboard;
    if (path == AppRoutesConst.checkout) return AppRoutesConst.cart;
    if (path.startsWith('/product/')) return AppRoutesConst.products;
    if (path == AppRoutesConst.register) return AppRoutesConst.login;
    if ([
      AppRoutesConst.orders,
      AppRoutesConst.wishlist,
      AppRoutesConst.about,
      AppRoutesConst.help,
      AppRoutesConst.addresses,
      AppRoutesConst.paymentMethods,
      AppRoutesConst.editProfile,
      '/privacy-security',
      '/notifications'
    ].contains(path)) return AppRoutesConst.profile;
    return AppRoutesConst.home;
  }
}

/// Gives each main tab its own Navigator and retained scroll/form state.
class ShopTabScope extends InheritedWidget {
  final StatefulNavigationShell shell;
  const ShopTabScope({super.key, required this.shell, required super.child});
  static ShopTabScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShopTabScope>();
  @override
  bool updateShouldNotify(ShopTabScope oldWidget) =>
      oldWidget.shell != shell ||
      oldWidget.shell.currentIndex != shell.currentIndex;
}

/// First let Navigator close dialogs, pop children, and honor a form's PopScope.
/// Only handle a back event here when every active Navigator has reached its root.
class AppBackButtonDispatcher extends RootBackButtonDispatcher {
  final GoRouter router;
  bool _confirmingExit = false;
  AppBackButtonDispatcher(this.router);

  @override
  Future<bool> didPopRoute() async {
    if (await super.didPopRoute()) return true;

    final path = router.routeInformationProvider.value.uri.path;

    // Order history is opened with go() after checkout, so its previous
    // route may not be a useful part of the navigation stack. Send Back to
    // the profile tab explicitly before the root navigator can pop the shell.
    if (path == AppRoutesConst.orders) {
      router.go(AppRoutesConst.profile);
      return true;
    }

    // Pages such as the admin reel editor are pushed imperatively onto the
    // GoRouter navigator. Its delegate can decline the platform back event
    // even though that navigator still has a page to pop. Consume that page
    // here before falling through to the app-level exit behavior.
    final navigator = router.routerDelegate.navigatorKey.currentState;
    if (navigator?.canPop() == true) {
      navigator!.pop();
      return true;
    }

    if (AppNavigation.tabPaths.contains(path) && path != AppRoutesConst.home) {
      router.go(AppRoutesConst.home);
      return true;
    }
    if (![
      AppRoutesConst.home,
      AppRoutesConst.adminDashboard,
      AppRoutesConst.login,
      AppRoutesConst.loading
    ].contains(path)) {
      router.go(AppNavigation.parentFor(path));
      return true;
    }
    if (_confirmingExit) return true;
    final context = router.routerDelegate.navigatorKey.currentContext;
    if (context == null) return true;
    _confirmingExit = true;
    try {
      final exit = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
                scrollable: true,
                icon: const Icon(Icons.logout_rounded),
                title: const Text('Leave Sasta Bazar?'),
                content: const Text(
                    'You can come back and continue browsing anytime.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Keep browsing')),
                  FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Exit app'))
                ],
              ));
      if (exit == true) await SystemNavigator.pop();
    } finally {
      _confirmingExit = false;
    }
    return true;
  }
}
