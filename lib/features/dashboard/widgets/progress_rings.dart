import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/text_styles.dart';

/// Progress Rings Widget with animated dual-ring display
class ProgressRings extends StatelessWidget {
  final double caloriesProgress;
  final double proteinProgress;
  final int caloriesRemaining;
  final double proteinRemaining;
  final bool animate;

  const ProgressRings({
    super.key,
    required this.caloriesProgress,
    required this.proteinProgress,
    required this.caloriesRemaining,
    required this.proteinRemaining,
    this.animate = true,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 280,
      height: 280,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Background rings
          CustomPaint(
            size: const Size(280, 280),
            painter: _RingBackgroundPainter(),
          ),
          
          // Animated progress rings
          if (animate)
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 1500),
              curve: Curves.easeOutCubic,
              builder: (context, animValue, child) {
                return CustomPaint(
                  size: const Size(280, 280),
                  painter: _ProgressRingsPainter(
                    caloriesProgress: caloriesProgress * animValue,
                    proteinProgress: proteinProgress * animValue,
                  ),
                );
              },
            )
          else
            CustomPaint(
              size: const Size(280, 280),
              painter: _ProgressRingsPainter(
                caloriesProgress: caloriesProgress,
                proteinProgress: proteinProgress,
              ),
            ),
          
          // Center content
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$caloriesRemaining',
                style: AppTextStyles.h1.copyWith(
                  fontSize: 48,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                'kcal left',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.proteinRing.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${proteinRemaining.toStringAsFixed(0)}g protein left',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.proteinRing,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Background rings painter (gray tracks)
class _RingBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    
    // Outer ring track (calories)
    final outerPaint = Paint()
      ..color = AppColors.surface
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18
      ..strokeCap = StrokeCap.round;
    
    canvas.drawCircle(center, 120, outerPaint);
    
    // Inner ring track (protein)
    final innerPaint = Paint()
      ..color = AppColors.surface
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;
    
    canvas.drawCircle(center, 90, innerPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Progress rings painter with gradient arcs
class _ProgressRingsPainter extends CustomPainter {
  final double caloriesProgress;
  final double proteinProgress;

  _ProgressRingsPainter({
    required this.caloriesProgress,
    required this.proteinProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    
    // Outer ring (Calories) - Orange to Red gradient
    if (caloriesProgress > 0) {
      _drawGradientArc(
        canvas: canvas,
        center: center,
        radius: 120,
        strokeWidth: 18,
        progress: caloriesProgress,
        colors: [
          const Color(0xFFFF9800), // Orange
          const Color(0xFFFF5252), // Red
        ],
      );
    }
    
    // Inner ring (Protein) - Light Blue to Deep Blue gradient
    if (proteinProgress > 0) {
      _drawGradientArc(
        canvas: canvas,
        center: center,
        radius: 90,
        strokeWidth: 14,
        progress: proteinProgress,
        colors: [
          const Color(0xFF81D4FA), // Light Blue
          const Color(0xFF1565C0), // Deep Blue
        ],
      );
    }
  }

  void _drawGradientArc({
    required Canvas canvas,
    required Offset center,
    required double radius,
    required double strokeWidth,
    required double progress,
    required List<Color> colors,
  }) {
    final rect = Rect.fromCircle(center: center, radius: radius);
    
    // Create gradient
    final gradient = SweepGradient(
      startAngle: -math.pi / 2,
      endAngle: math.pi * 2 - math.pi / 2,
      colors: [...colors, colors.first],
      stops: const [0.0, 0.5, 1.0],
      transform: const GradientRotation(-math.pi / 2),
    );

    final paint = Paint()
      ..shader = gradient.createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    // Draw arc (starting from top, going clockwise)
    final sweepAngle = 2 * math.pi * progress;
    canvas.drawArc(
      rect,
      -math.pi / 2, // Start from top
      sweepAngle,
      false,
      paint,
    );

    // Add glow effect
    final glowPaint = Paint()
      ..shader = gradient.createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth + 4
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweepAngle,
      false,
      glowPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ProgressRingsPainter oldDelegate) {
    return oldDelegate.caloriesProgress != caloriesProgress ||
           oldDelegate.proteinProgress != proteinProgress;
  }
}

/// Compact Progress Rings for smaller displays
class CompactProgressRings extends StatelessWidget {
  final double caloriesProgress;
  final double proteinProgress;
  final double size;

  const CompactProgressRings({
    super.key,
    required this.caloriesProgress,
    required this.proteinProgress,
    this.size = 60,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _CompactRingsPainter(
          caloriesProgress: caloriesProgress,
          proteinProgress: proteinProgress,
        ),
      ),
    );
  }
}

class _CompactRingsPainter extends CustomPainter {
  final double caloriesProgress;
  final double proteinProgress;

  _CompactRingsPainter({
    required this.caloriesProgress,
    required this.proteinProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = size.width / 2 - 4;
    final innerRadius = outerRadius - 10;

    // Background tracks
    final bgPaint = Paint()
      ..color = AppColors.surface
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, outerRadius, bgPaint);
    canvas.drawCircle(center, innerRadius, bgPaint..strokeWidth = 4);

    // Calories progress
    if (caloriesProgress > 0) {
      final calPaint = Paint()
        ..color = AppColors.caloriesRing
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: outerRadius),
        -math.pi / 2,
        2 * math.pi * caloriesProgress,
        false,
        calPaint,
      );
    }

    // Protein progress
    if (proteinProgress > 0) {
      final protPaint = Paint()
        ..color = AppColors.proteinRing
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: innerRadius),
        -math.pi / 2,
        2 * math.pi * proteinProgress,
        false,
        protPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CompactRingsPainter oldDelegate) {
    return oldDelegate.caloriesProgress != caloriesProgress ||
           oldDelegate.proteinProgress != proteinProgress;
  }
}
