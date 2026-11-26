import 'dart:math' as math;
import 'package:flutter/material.dart';

class SimulatedPizzaIllustration extends StatelessWidget {
  final String illustrationKey;
  final double size;

  const SimulatedPizzaIllustration({
    super.key,
    required this.illustrationKey,
    this.size = 110,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _PizzaCanvasPainter(illustrationKey: illustrationKey),
      ),
    );
  }
}

class _PizzaCanvasPainter extends CustomPainter {
  final String illustrationKey;

  _PizzaCanvasPainter({required this.illustrationKey});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;

    if (illustrationKey == 'limonata' || illustrationKey == 'tiramisu') {
      _paintDrinkOrDessert(canvas, center, radius);
      return;
    }

    // 1. Croûte dorée cuite au feu de bois
    final crustPaint = Paint()
      ..shader = const RadialGradient(
        colors: [Color(0xFFF59E0B), Color(0xFFB45309)],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius * 0.94, crustPaint);

    // 2. Base Sauce Tomate ou Crème Blanche
    final isCreamBase = illustrationKey == 'quattro_formaggi' ||
        illustrationKey == 'tartufo' ||
        illustrationKey == 'capra_miel';
    final saucePaint = Paint()
      ..color = isCreamBase ? const Color(0xFFFEF3C7) : const Color(0xFFDC2626);
    canvas.drawCircle(center, radius * 0.78, saucePaint);

    // 3. Mozzarella fondue
    final cheesePaint = Paint()..color = const Color(0xFFFFFBEB).withValues(alpha: 0.88);
    canvas.drawCircle(center, radius * 0.70, cheesePaint);

    // 4. Garnitures spécifiques selon la recette
    final toppingPaint = Paint()..style = PaintingStyle.fill;
    for (int i = 0; i < 6; i++) {
      final angle = (i * math.pi / 3) + 0.3;
      final pos = Offset(
        center.dx + math.cos(angle) * radius * 0.42,
        center.dy + math.sin(angle) * radius * 0.42,
      );

      if (illustrationKey == 'diavola' || illustrationKey == 'nduja') {
        toppingPaint.color = const Color(0xFF991B1B);
        canvas.drawCircle(pos, radius * 0.14, toppingPaint);
      } else if (illustrationKey == 'regina' || illustrationKey == 'tartufo') {
        toppingPaint.color = const Color(0xFF78716C);
        canvas.drawCircle(pos, radius * 0.12, toppingPaint);
      } else if (illustrationKey == 'ortolana') {
        toppingPaint.color = const Color(0xFF15803D);
        canvas.drawCircle(pos, radius * 0.11, toppingPaint);
      } else {
        toppingPaint.color = const Color(0xFF16A34A);
        canvas.drawOval(
          Rect.fromCenter(center: pos, width: radius * 0.20, height: radius * 0.11),
          toppingPaint,
        );
      }
    }
  }

  void _paintDrinkOrDessert(Canvas canvas, Offset center, double radius) {
    final bgPaint = Paint()
      ..color = illustrationKey == 'limonata'
          ? const Color(0xFFFEF08A)
          : const Color(0xFFD6D3D1);
    canvas.drawCircle(center, radius * 0.88, bgPaint);

    final accentPaint = Paint()
      ..color = illustrationKey == 'limonata'
          ? const Color(0xFFEAB308)
          : const Color(0xFF57534E);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: center, width: radius * 0.8, height: radius * 0.9),
        const Radius.circular(10),
      ),
      accentPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _PizzaCanvasPainter oldDelegate) =>
      oldDelegate.illustrationKey != illustrationKey;
}
