import 'package:flutter/material.dart';

/// Drawn shop (striped awning, window, door, plant and parcels) shown beside the dashboard welcome.
class ShopArt extends StatelessWidget {
  const ShopArt({super.key, this.width = 108});
  final double width;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: CustomPaint(size: Size(width, width * 0.62), painter: const _ShopPainter()),
    );
  }
}

/// Drawn on a 116 x 72 board and scaled to the asked size.
class _ShopPainter extends CustomPainter {
  const _ShopPainter();

  static const _orange = Color(0xFFF49A00);
  static const _cream = Color(0xFFFFF3DE);
  static const _green = Color(0xFF3FAE6A);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 116, size.height / 72);
    final p = Paint()..isAntiAlias = true;

    void rect(double x, double y, double w, double h, Color c, [double r = 0]) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)), p..color = c);
    }

    // soft backdrop and ground
    canvas.drawCircle(const Offset(62, 46), 40, p..color = const Color(0xFFEAF3FF));
    rect(2, 69, 112, 3, const Color(0xFFDCE6F2), 1.5);

    // shop wall
    rect(27, 24, 68, 45, _cream, 2);

    // window with cross bars
    rect(33, 39, 28, 22, const Color(0xFFBFE3F7), 2);
    rect(46, 39, 2, 22, Colors.white);
    rect(33, 49, 28, 2, Colors.white);
    rect(31, 61, 32, 3, const Color(0xFFE8C48A), 1.5);

    // door with handle
    rect(68, 39, 20, 30, _green, 2);
    rect(71, 42, 14, 14, const Color(0xFFCDEBFA), 1.5);
    canvas.drawCircle(const Offset(72, 60), 1.4, p..color = Colors.white);

    // sign board above the awning
    rect(36, 3, 50, 10, _orange, 3);
    rect(46, 7, 30, 2.4, Colors.white, 1.2);

    // striped awning with a scalloped edge
    const stripes = 8;
    const left = 22.0, top = 12.0, width = 78.0, step = width / stripes;
    for (var i = 0; i < stripes; i++) {
      final color = i.isEven ? _orange : Colors.white;
      final x = left + i * step;
      final topX = left + 6 + i * (width - 12) / stripes;
      final path = Path()
        ..moveTo(topX, top)
        ..lineTo(topX + (width - 12) / stripes, top)
        ..lineTo(x + step, top + 17)
        ..lineTo(x, top + 17)
        ..close();
      canvas.drawPath(path, p..color = color);
      canvas.drawArc(Rect.fromLTWH(x, top + 12, step, 10), 0, 3.1416, false, p..color = color);
    }

    // plant on the left
    canvas.drawOval(const Rect.fromLTWH(8, 41, 11, 20), p..color = _green);
    canvas.drawOval(const Rect.fromLTWH(14, 48, 10, 15), p..color = const Color(0xFF2F9456));
    rect(10, 59, 13, 10, const Color(0xFFD9822B), 2);

    // parcels on the right
    rect(96, 55, 16, 14, const Color(0xFFD99A52), 1.5);
    rect(103, 55, 2.5, 14, const Color(0xFFF3CF98));
    rect(99, 45, 11, 10, const Color(0xFFE8B06A), 1.5);
    rect(103.5, 45, 2, 10, const Color(0xFFF8DDB4));
  }

  @override
  bool shouldRepaint(covariant _ShopPainter oldDelegate) => false;
}
