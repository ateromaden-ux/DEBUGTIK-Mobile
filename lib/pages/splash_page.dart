import 'dart:async';

import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/offline_cache_service.dart';
import 'home_page.dart';
import 'login_page.dart';

/// Halaman pembuka: dicek sekali saat app baru dibuka untuk menentukan
/// tujuan pertama — langsung ke HomePage (kalau sudah pernah login)
/// atau ke LoginPage (kalau belum). Dipakai sebagai `home:` di main.dart.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _introController;
  late final Animation<double> _logoScale;
  late final Animation<double> _introOpacity;
  bool _motionConfigured = false;

  @override
  void initState() {
    super.initState();
    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 680),
    );
    _logoScale = Tween<double>(begin: 0.88, end: 1).animate(
      CurvedAnimation(parent: _introController, curve: Curves.easeOutCubic),
    );
    _introOpacity = CurvedAnimation(
      parent: _introController,
      curve: Curves.easeOut,
    );
    _checkLoginStatus();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_motionConfigured) return;
    _motionConfigured = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _introController.value = 1;
    } else {
      _introController.forward();
    }
  }

  @override
  void dispose() {
    _introController.dispose();
    super.dispose();
  }

  Future<void> _checkLoginStatus() async {
    final user = await AuthService.validateSession();
    if (!mounted) return;

    unawaited(_syncPendingProgress());
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => user != null ? const HomePage() : const LoginPage(),
      ),
    );
  }

  Future<void> _syncPendingProgress() async {
    try {
      await OfflineCacheService.syncPendingProgress();
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'offline progress sync',
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      backgroundColor: scheme.surfaceContainerLowest,
      body: Semantics(
        liveRegion: true,
        label: 'Menyiapkan DebugTIK',
        child: Center(
          child: FadeTransition(
            opacity: _introOpacity,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ScaleTransition(
                  scale: _logoScale,
                  child: Container(
                    width: 120,
                    height: 120,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: scheme.surface,
                      borderRadius: BorderRadius.circular(34),
                      border: Border.all(color: scheme.outlineVariant),
                      boxShadow: [
                        BoxShadow(
                          color: scheme.primary.withValues(
                            alpha:
                                Theme.of(context).brightness == Brightness.dark
                                ? 0.18
                                : 0.1,
                          ),
                          blurRadius: 28,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Image.asset(
                      'assets/images/app_logo.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'DebugTIK',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Portal Belajar Informatika',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: 24,
                  height: 24,
                  child: reduceMotion
                      ? Icon(Icons.hourglass_top_rounded, color: scheme.primary)
                      : CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: scheme.primary,
                        ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Menyiapkan ruang belajar…',
                  style: Theme.of(context).textTheme.labelMedium
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
