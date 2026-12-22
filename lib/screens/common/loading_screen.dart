import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../core/routes/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/providers/auth_provider.dart';

class LoadingScreen extends StatefulWidget {
  const LoadingScreen({super.key});
  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen> {
  late AuthProvider _auth;
  Timer? _minimumTimer;
  Timer? _timeoutTimer;
  bool _minimumElapsed = false;
  bool _timedOut = false;
  bool _leaving = false;
  @override
  void initState() {
    super.initState();
    _auth = context.read<AuthProvider>()..addListener(_onAuthChanged);
    _minimumTimer = Timer(const Duration(milliseconds: 650), () {
      _minimumElapsed = true;
      _onAuthChanged();
    });
    _startTimeout();
  }

  void _startTimeout() {
    _timeoutTimer?.cancel();
    _timeoutTimer = Timer(const Duration(seconds: 12), () {
      if (mounted && !_leaving) setState(() => _timedOut = true);
    });
  }

  void _onAuthChanged() {
    if (!mounted || !_minimumElapsed || !_auth.isInitialized || _leaving)
      return;
    _leaving = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.go(!_auth.isLoggedIn
          ? AppRoutesConst.login
          : _auth.isAdmin
              ? AppRoutesConst.adminDashboard
              : AppRoutesConst.home);
    });
    setState(() {});
  }

  @override
  void dispose() {
    _minimumTimer?.cancel();
    _timeoutTimer?.cancel();
    _auth.removeListener(_onAuthChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
            child: Center(
                child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TweenAnimationBuilder<double>(
                tween: Tween(begin: .85, end: 1),
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeOutCubic,
                builder: (_, scale, child) =>
                    Transform.scale(scale: scale, child: child),
                child: Image.asset('assets/images/sasta_bazar_logo.png',
                    height: 160, width: 160)),
            const SizedBox(height: 28),
            const Text('Everyday finds. Thoughtfully priced.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, color: AppTheme.secondaryColor)),
            const SizedBox(height: 32),
            if (!_timedOut) ...[
              const SizedBox(
                  height: 3, width: 100, child: LinearProgressIndicator()),
              const SizedBox(height: 16),
              const Text('Restoring your session…',
                  style: TextStyle(
                      color: AppTheme.textSecondaryColor, fontSize: 12)),
            ] else ...[
              const Text('Your session is taking longer than expected.',
                  textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                  onPressed: () {
                    setState(() => _timedOut = false);
                    _startTimeout();
                    _auth.retryInitialization();
                  },
                  child: const Text('Try again')),
            ],
          ]),
        ))),
      );
}
