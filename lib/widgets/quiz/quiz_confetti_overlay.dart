import 'dart:math' as math;

import 'package:flutter/material.dart';

class QuizConfettiOverlay extends StatefulWidget {
  const QuizConfettiOverlay({super.key});

  @override
  State<QuizConfettiOverlay> createState() => QuizConfettiOverlayState();
}

class QuizConfettiOverlayState extends State<QuizConfettiOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  bool get isAnimating => _controller.isAnimating;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
  }

  void play() {
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: SizedBox.expand(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) => CustomPaint(
              painter: _QuizConfettiPainter(progress: _controller.value),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuizConfettiPainter extends CustomPainter {
  const _QuizConfettiPainter({required this.progress});

  final double progress;

  static const _colors = [
    Color(0xFF0284C7),
    Color(0xFF14B8A6),
    Color(0xFFF59E0B),
    Color(0xFF8B5CF6),
    Color(0xFFFB7185),
  ];

  static double _noise(int seed) {
    final value = math.sin(seed * 127.1 + 311.7) * 43758.5453;
    return value - value.floorToDouble();
  }

  @override
  void paint(Canvas canvas, Size size) {
    const durationSeconds = 1.5;
    final baseY = size.height - 12;

    for (var index = 0; index < 64; index++) {
      final side = index < 32 ? 0 : 1;
      final particle = index % 32;
      final seed = particle + side * 97;
      final delay = _noise(seed + 1) * 0.12;
      final age = progress * durationSeconds - delay;
      final lifetime = 0.8 + _noise(seed + 2) * 0.62;
      if (age < 0 || age > lifetime) continue;

      final horizontalSpeed = size.width * (0.16 + _noise(seed + 3) * 0.32);
      final upwardSpeed = size.height * (0.48 + _noise(seed + 4) * 0.36);
      final gravity = size.height * (0.42 + _noise(seed + 5) * 0.24);
      final x = side == 0
          ? horizontalSpeed * age
          : size.width - horizontalSpeed * age;
      final y = baseY - upwardSpeed * age + 0.5 * gravity * age * age;
      final fade = ((lifetime - age) / 0.3).clamp(0.0, 1.0);
      final color = _colors[particle % _colors.length].withValues(alpha: fade);
      final paint = Paint()..color = color;
      final width = 4 + _noise(seed + 6) * 4;
      final height = 7 + _noise(seed + 7) * 7;
      final rotation =
          (side == 0 ? 1 : -1) *
          (age * (5 + _noise(seed + 8) * 7) + _noise(seed + 9) * math.pi);

      canvas
        ..save()
        ..translate(x, y)
        ..rotate(rotation);
      if (particle % 5 == 0) {
        canvas.drawCircle(Offset.zero, width / 2, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: width, height: height),
            const Radius.circular(1.5),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_QuizConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
