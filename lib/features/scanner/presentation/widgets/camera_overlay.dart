import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';

/// Camera overlay with a scanning frame guide
class CameraOverlay extends StatelessWidget {
  const CameraOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _OverlayPainter(),
      child: const SizedBox.expand(),
    );
  }
}

class _OverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double frameWidth = size.width * 0.8;
    final double frameHeight = frameWidth * 0.7; // 4:3 aspect ratio
    final double left = (size.width - frameWidth) / 2;
    final double top = (size.height - frameHeight) / 2 - 50;

    // Dark overlay
    final overlayPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, top, frameWidth, frameHeight),
          const Radius.circular(16),
        ),
      )
      ..fillType = PathFillType.evenOdd;

    canvas.drawPath(
      overlayPath,
      Paint()..color = Colors.black.withValues(alpha: 0.6),
    );

    // Frame border
    final frameRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(left, top, frameWidth, frameHeight),
      const Radius.circular(16),
    );

    // Animated border effect - corners only
    final borderPaint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    final cornerLength = 30.0;

    // Top-left corner
    canvas.drawPath(
      Path()
        ..moveTo(left, top + cornerLength)
        ..lineTo(left, top + 16)
        ..arcToPoint(
          Offset(left + 16, top),
          radius: const Radius.circular(16),
        )
        ..lineTo(left + cornerLength, top),
      borderPaint,
    );

    // Top-right corner
    canvas.drawPath(
      Path()
        ..moveTo(left + frameWidth - cornerLength, top)
        ..lineTo(left + frameWidth - 16, top)
        ..arcToPoint(
          Offset(left + frameWidth, top + 16),
          radius: const Radius.circular(16),
        )
        ..lineTo(left + frameWidth, top + cornerLength),
      borderPaint,
    );

    // Bottom-left corner
    canvas.drawPath(
      Path()
        ..moveTo(left, top + frameHeight - cornerLength)
        ..lineTo(left, top + frameHeight - 16)
        ..arcToPoint(
          Offset(left + 16, top + frameHeight),
          radius: const Radius.circular(16),
        )
        ..lineTo(left + cornerLength, top + frameHeight),
      borderPaint,
    );

    // Bottom-right corner
    canvas.drawPath(
      Path()
        ..moveTo(left + frameWidth - cornerLength, top + frameHeight)
        ..lineTo(left + frameWidth - 16, top + frameHeight)
        ..arcToPoint(
          Offset(left + frameWidth, top + frameHeight - 16),
          radius: const Radius.circular(16),
        )
        ..lineTo(left + frameWidth, top + frameHeight - cornerLength),
      borderPaint,
    );

    // Subtle frame border
    canvas.drawRRect(
      frameRect,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
