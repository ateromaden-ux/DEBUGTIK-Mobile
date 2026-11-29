import 'dart:math';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Header autentikasi modern dengan gradien elegan dan logo DebugTIK.
class AuthHeader extends StatelessWidget {
  final double height;
  final String? title;
  final String? subtitle;

  const AuthHeader({super.key, this.height = 220, this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: const HeaderWaveClipper(),
      child: Container(
        height: height,
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF034A75), // Rich deep brand blue
              Color(0xFF0284C7), // Primary sky blue
              Color(0xFF0EA5E9), // Bright modern cyan
            ],
            stops: [0.0, 0.55, 1.0],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Logo DebugTIK
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.14),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.terminal_rounded,
                      color: Color(0xFF0284C7),
                      size: 30,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    title ?? 'DebugTIK',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.20),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.30),
                        width: 1,
                      ),
                    ),
                    child: Text(
                      subtitle ?? 'PORTAL SISWA',
                      style: const TextStyle(
                        color: Color(0xFFE0F2FE),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Clipper dengan lengkungan bawah halus agar menyatu dengan layar putih.
class HeaderWaveClipper extends CustomClipper<Path> {
  const HeaderWaveClipper();

  @override
  Path getClip(Size size) {
    if (size.width <= 0 || size.height <= 0) return Path();
    final path = Path();
    path.lineTo(0, size.height - 24);
    path.quadraticBezierTo(
      size.width / 2,
      size.height + 4,
      size.width,
      size.height - 24,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}

/// Efek animasi gelembung melayang lembut khusus untuk latar belakang putih/terang.
class LightBackgroundBubbles extends StatefulWidget {
  const LightBackgroundBubbles({super.key});

  @override
  State<LightBackgroundBubbles> createState() => _LightBackgroundBubblesState();
}

class _LightBackgroundBubblesState extends State<LightBackgroundBubbles>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return CustomPaint(
          size: Size.infinite,
          painter: _LightBubblePainter(_controller.value),
        );
      },
    );
  }
}

class _LightBubblePainter extends CustomPainter {
  final double progress;
  _LightBubblePainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    // Spesifikasi 7 gelembung lembut melayang di layar putih
    const bubbleConfigs = [
      (
        xRatio: 0.12,
        yOffset: 0.18,
        radius: 38.0,
        speed: 1.0,
        colorAlpha: 0.045,
      ),
      (
        xRatio: 0.85,
        yOffset: 0.28,
        radius: 46.0,
        speed: 1.2,
        colorAlpha: 0.040,
      ),
      (
        xRatio: 0.30,
        yOffset: 0.55,
        radius: 28.0,
        speed: 0.8,
        colorAlpha: 0.050,
      ),
      (
        xRatio: 0.72,
        yOffset: 0.68,
        radius: 54.0,
        speed: 1.1,
        colorAlpha: 0.035,
      ),
      (
        xRatio: 0.18,
        yOffset: 0.82,
        radius: 34.0,
        speed: 0.9,
        colorAlpha: 0.045,
      ),
      (
        xRatio: 0.90,
        yOffset: 0.88,
        radius: 24.0,
        speed: 1.3,
        colorAlpha: 0.055,
      ),
      (
        xRatio: 0.50,
        yOffset: 0.94,
        radius: 42.0,
        speed: 1.0,
        colorAlpha: 0.038,
      ),
    ];

    for (int i = 0; i < bubbleConfigs.length; i++) {
      final config = bubbleConfigs[i];
      final paint = Paint()
        ..color = AppColors.sky600.withValues(alpha: config.colorAlpha);

      // Gerakan melayang vertikal dan gelombang horizontal lembut
      final floatingY =
          (size.height * config.yOffset +
              sin((progress * 2 * pi * config.speed) + i) * 18) %
          size.height;
      final floatingX =
          (size.width * config.xRatio +
              cos((progress * 2 * pi * config.speed * 0.7) + i) * 14) %
          size.width;

      if (!floatingX.isNaN &&
          !floatingY.isNaN &&
          !floatingX.isInfinite &&
          !floatingY.isInfinite) {
        canvas.drawCircle(Offset(floatingX, floatingY), config.radius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_LightBubblePainter oldDelegate) => true;
}
