import 'dart:math' as math;
import 'package:flutter/material.dart';

/// A subtle, repeating eight-point Islamic star pattern used as a restrained
/// decorative background accent. Drawn with low opacity so it never competes
/// with content or harms contrast.
class IslamicPatternPainter extends CustomPainter {
  final Color color;
  final double opacity;
  final double tile;

  IslamicPatternPainter({
    required this.color,
    this.opacity = 0.05,
    this.tile = 54,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (double y = -tile; y < size.height + tile; y += tile) {
      for (double x = -tile; x < size.width + tile; x += tile) {
        _drawStar(canvas, Offset(x + tile / 2, y + tile / 2), tile * 0.42, paint);
      }
    }
  }

  void _drawStar(Canvas canvas, Offset center, double r, Paint paint) {
    final path = Path();
    const points = 8;
    for (int i = 0; i < points * 2; i++) {
      final radius = i.isEven ? r : r * 0.42;
      final angle = (math.pi / points) * i - math.pi / 2;
      final p = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant IslamicPatternPainter old) =>
      old.color != color || old.opacity != opacity || old.tile != tile;
}

/// Convenience widget that paints the pattern behind [child].
class PatternBackground extends StatelessWidget {
  final Widget child;
  final double opacity;
  const PatternBackground({super.key, required this.child, this.opacity = 0.04});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: IslamicPatternPainter(color: color, opacity: opacity),
          ),
        ),
        child,
      ],
    );
  }
}
