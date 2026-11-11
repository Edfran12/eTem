import 'package:flutter/material.dart';

class SneakerIllustration extends StatelessWidget {
  const SneakerIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return const CustomPaint(size: Size(94, 68), painter: _SneakerPainter());
  }
}

class _SneakerPainter extends CustomPainter {
  const _SneakerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final shoe = Path()
      ..moveTo(size.width * 0.09, size.height * 0.68)
      ..cubicTo(
        size.width * 0.16,
        size.height * 0.60,
        size.width * 0.22,
        size.height * 0.44,
        size.width * 0.29,
        size.height * 0.39,
      )
      ..cubicTo(
        size.width * 0.37,
        size.height * 0.34,
        size.width * 0.42,
        size.height * 0.57,
        size.width * 0.55,
        size.height * 0.62,
      )
      ..cubicTo(
        size.width * 0.65,
        size.height * 0.66,
        size.width * 0.69,
        size.height * 0.48,
        size.width * 0.76,
        size.height * 0.48,
      )
      ..cubicTo(
        size.width * 0.82,
        size.height * 0.48,
        size.width * 0.85,
        size.height * 0.56,
        size.width * 0.92,
        size.height * 0.60,
      )
      ..cubicTo(
        size.width * 0.98,
        size.height * 0.64,
        size.width * 0.98,
        size.height * 0.72,
        size.width * 0.91,
        size.height * 0.76,
      )
      ..cubicTo(
        size.width * 0.75,
        size.height * 0.82,
        size.width * 0.35,
        size.height * 0.80,
        size.width * 0.15,
        size.height * 0.77,
      )
      ..cubicTo(
        size.width * 0.08,
        size.height * 0.76,
        size.width * 0.06,
        size.height * 0.71,
        size.width * 0.09,
        size.height * 0.68,
      )
      ..close();

    final sole = Path()
      ..moveTo(size.width * 0.10, size.height * 0.72)
      ..cubicTo(
        size.width * 0.31,
        size.height * 0.78,
        size.width * 0.70,
        size.height * 0.78,
        size.width * 0.93,
        size.height * 0.71,
      )
      ..lineTo(size.width * 0.91, size.height * 0.78)
      ..cubicTo(
        size.width * 0.72,
        size.height * 0.85,
        size.width * 0.31,
        size.height * 0.84,
        size.width * 0.14,
        size.height * 0.80,
      )
      ..close();

    canvas.drawShadow(shoe, const Color(0x33173738), 3, true);
    canvas.drawPath(sole, Paint()..color = const Color(0xFFD8DEDC));
    canvas.drawPath(shoe, Paint()..color = Colors.white);
    canvas.drawPath(
      shoe,
      Paint()
        ..color = const Color(0xFFD5DCDA)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );

    final detailsPaint = Paint()
      ..color = const Color(0xFF9AA6A3)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    for (var index = 0; index < 3; index++) {
      final startX = size.width * (0.40 + index * 0.045);
      final startY = size.height * (0.49 + index * 0.018);
      canvas.drawLine(
        Offset(startX, startY),
        Offset(startX + size.width * 0.065, startY + size.height * 0.04),
        detailsPaint,
      );
    }

    final heel = Path()
      ..moveTo(size.width * 0.20, size.height * 0.51)
      ..lineTo(size.width * 0.27, size.height * 0.55)
      ..lineTo(size.width * 0.23, size.height * 0.68)
      ..lineTo(size.width * 0.15, size.height * 0.65)
      ..close();
    canvas.drawPath(heel, Paint()..color = const Color(0xFFE7EBE9));
  }

  @override
  bool shouldRepaint(covariant _SneakerPainter oldDelegate) => false;
}
