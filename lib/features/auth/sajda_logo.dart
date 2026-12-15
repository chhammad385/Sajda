import 'package:flutter/material.dart';

/// The same paths and palette as Android's adaptive launcher foreground.
class SajdaLogo extends StatelessWidget {
  const SajdaLogo({super.key});
  @override
  Widget build(BuildContext context) => Center(
    child: Semantics(label: 'Sajda app logo', image: true,
      child: ClipRRect(borderRadius: BorderRadius.circular(20),
        child: CustomPaint(size: const Size(88, 88), painter: _LogoPainter()))));
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 108, size.height / 108);
    canvas.drawRect(const Rect.fromLTWH(0, 0, 108, 108), Paint()..color = const Color(0xFF174D3A));
    canvas.drawCircle(const Offset(54, 24), 30, Paint()..color = const Color(0x29DCC38F));
    final outer = [54.0,26.0,58.4,43.38,73.8,34.2,64.62,49.6,82.0,54.0,64.62,58.4,73.8,73.8,58.4,64.62,54.0,82.0,49.6,64.62,34.2,73.8,43.38,58.4,26.0,54.0,43.38,49.6,34.2,34.2,49.6,43.38];
    final inner = [54.0,38.0,57.0,51.0,70.0,54.0,57.0,57.0,54.0,70.0,51.0,57.0,38.0,54.0,51.0,51.0];
    void polygon(List<double> points, Color color) {
      final path = Path()..moveTo(points[0], points[1]);
      for (var i = 2; i < points.length; i += 2) { path.lineTo(points[i], points[i+1]); }
      canvas.drawPath(path..close(), Paint()..color = color);
    }
    polygon(outer, const Color(0xFFDCC38F));
    polygon(inner, const Color(0xD9174D3A));
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
