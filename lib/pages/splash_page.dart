import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/offline_cache_service.dart';
import 'home_page.dart';
import 'login_page.dart';

/// Menyiapkan sesi sebelum membuka halaman Beranda atau Login.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with TickerProviderStateMixin {
  static const _fullMotionDuration = Duration(milliseconds: 2200);
  static const _reducedMotionDuration = Duration(milliseconds: 400);

  late final AnimationController _entryController;
  late final AnimationController _orbitController;
  late final AnimationController _progressController;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _textOpacity;
  late final Animation<Offset> _textSlide;
  Timer? _minimumDisplayTimer;

  final _motionPreferenceReady = Completer<void>();
  final _minimumDisplayTimeElapsed = Completer<void>();
  bool _motionConfigured = false;
  bool _reduceMotion = false;
  bool _sessionChecked = false;
  bool _isReady = false;

  @override
  void initState() {
    super.initState();

    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _orbitController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );
    _progressController = AnimationController(
      vsync: this,
      duration: _fullMotionDuration,
    );

    _logoScale = CurvedAnimation(
      parent: _entryController,
      curve: Curves.easeOutBack,
    );
    _logoOpacity = CurvedAnimation(
      parent: _entryController,
      curve: Curves.easeOut,
    );
    _textOpacity = CurvedAnimation(
      parent: _entryController,
      curve: const Interval(0.35, 1, curve: Curves.easeOut),
    );
    _textSlide = Tween<Offset>(begin: const Offset(0, 0.18), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _entryController,
            curve: const Interval(0.35, 1, curve: Curves.easeOutCubic),
          ),
        );

    _checkLoginStatus();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_motionConfigured) return;

    _motionConfigured = true;
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    _minimumDisplayTimer = Timer(
      _reduceMotion ? _reducedMotionDuration : _fullMotionDuration,
      _completeMinimumDisplayTime,
    );

    if (_reduceMotion) {
      _entryController.value = 1;
      _progressController.value = 1;
    } else {
      _entryController.forward();
      _orbitController.repeat();
      _progressController.forward();
    }

    _motionPreferenceReady.complete();
  }

  @override
  void dispose() {
    _minimumDisplayTimer?.cancel();
    _completeMinimumDisplayTime();
    _entryController.dispose();
    _orbitController.dispose();
    _progressController.dispose();
    super.dispose();
  }

  Future<void> _checkLoginStatus() async {
    final sessionCheck = AuthService.validateSession();
    await _motionPreferenceReady.future;

    final user = await sessionCheck;
    if (!mounted) return;

    setState(() => _sessionChecked = true);
    await _minimumDisplayTimeElapsed.future;
    if (!mounted) return;

    setState(() => _isReady = true);
    if (!_reduceMotion) {
      await Future<void>.delayed(const Duration(milliseconds: 180));
      if (!mounted) return;
    }

    unawaited(_syncPendingProgress());
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (_, _, _) =>
            user != null ? const HomePage() : const LoginPage(),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  void _completeMinimumDisplayTime() {
    if (!_minimumDisplayTimeElapsed.isCompleted) {
      _minimumDisplayTimeElapsed.complete();
    }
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

  String get _statusText {
    if (_isReady) return 'Siap belajar!';
    if (_sessionChecked) return 'Menyiapkan ruang belajar...';
    return 'Memeriksa sesi akun...';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: scheme.surfaceContainerLowest,
      body: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: Center(
                child: AnimatedBuilder(
                  animation: _orbitController,
                  builder: (context, child) {
                    final pulse = _reduceMotion
                        ? 0.0
                        : math.sin(_orbitController.value * 2 * math.pi);
                    final diameter = 260 + pulse * 16;

                    return Container(
                      width: diameter,
                      height: diameter,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            scheme.primary.withValues(alpha: 0.14),
                            scheme.secondary.withValues(alpha: 0.05),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 24,
                ),
                child: Semantics(
                  liveRegion: true,
                  label: _statusText,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FadeTransition(
                        opacity: _logoOpacity,
                        child: ScaleTransition(
                          scale: _logoScale,
                          child: _OrbitingLogo(
                            animation: _orbitController,
                            reduceMotion: _reduceMotion,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      FadeTransition(
                        opacity: _textOpacity,
                        child: SlideTransition(
                          position: _textSlide,
                          child: _BrandTitle(
                            textTheme: theme.textTheme,
                            colorScheme: scheme,
                          ),
                        ),
                      ),
                      const SizedBox(height: 36),
                      _LoadingProgress(
                        animation: _progressController,
                        status: _statusText,
                        isReady: _isReady,
                        colorScheme: scheme,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OrbitingLogo extends StatelessWidget {
  const _OrbitingLogo({required this.animation, required this.reduceMotion});

  final Animation<double> animation;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return SizedBox(
      width: 140,
      height: 140,
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, child) {
          final angle = reduceMotion ? 0.0 : animation.value * 2 * math.pi;
          final floatY = reduceMotion ? 0.0 : math.sin(angle) * 4;

          return Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 122,
                height: 122,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: scheme.primary.withValues(alpha: 0.24),
                    width: 1.5,
                  ),
                ),
              ),
              Transform.translate(
                offset: Offset(math.cos(angle) * 58, math.sin(angle) * 58),
                child: _MiniOrbitBadge(
                  icon: Icons.verified_user_rounded,
                  color: scheme.primary,
                ),
              ),
              Transform.translate(
                offset: Offset(
                  math.cos(angle + math.pi) * 58,
                  math.sin(angle + math.pi) * 58,
                ),
                child: _MiniOrbitBadge(
                  icon: Icons.emoji_events_rounded,
                  color: scheme.secondary,
                ),
              ),
              Transform.translate(
                offset: Offset(0, floatY),
                child: Container(
                  width: 82,
                  height: 82,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [scheme.primary, scheme.secondary],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: scheme.primary.withValues(alpha: 0.28),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.terminal_rounded,
                    color: scheme.onPrimary,
                    size: 42,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MiniOrbitBadge extends StatelessWidget {
  const _MiniOrbitBadge({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        color: scheme.surface,
        shape: BoxShape.circle,
        border: Border.all(color: scheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withValues(alpha: 0.12),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Icon(icon, size: 15, color: color),
    );
  }
}

class _BrandTitle extends StatelessWidget {
  const _BrandTitle({required this.textTheme, required this.colorScheme});

  final TextTheme textTheme;
  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            Text(
              'DebugTIK',
              style: textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: colorScheme.secondaryContainer,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: colorScheme.outlineVariant),
              ),
              child: Text(
                'EduTIK',
                style: textTheme.labelMedium?.copyWith(
                  color: colorScheme.onSecondaryContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Portal Belajar Informatika',
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _LoadingProgress extends StatelessWidget {
  const _LoadingProgress({
    required this.animation,
    required this.status,
    required this.isReady,
    required this.colorScheme,
  });

  final Animation<double> animation;
  final String status;
  final bool isReady;
  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 260),
      child: SizedBox(
        width: double.infinity,
        child: AnimatedBuilder(
          animation: animation,
          builder: (context, child) {
            final progress = isReady ? 1.0 : animation.value * 0.82;
            final percent = (progress * 100).round();

            return Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: SizedBox(
                    height: 6,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ColoredBox(color: colorScheme.surfaceContainerHigh),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor: progress,
                            heightFactor: 1,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    colorScheme.primary,
                                    colorScheme.secondary,
                                  ],
                                ),
                              ),
                              child: const SizedBox.expand(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        status,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(color: colorScheme.onSurfaceVariant),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$percent%',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
