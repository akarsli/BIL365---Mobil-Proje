import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Uygulama ikonundaki saat logosu (10:10'u gösteren kadran).
///
/// [withBackground] true ise kadran, ikondaki gibi lacivert degrade bir
/// dairenin içinde çizilir; false ise yalnızca beyaz kadran çizilir
/// (zaten lacivert olan zeminler için).
class ClockMark extends StatelessWidget {
  const ClockMark({super.key, this.size = 80, this.withBackground = true});

  final double size;
  final bool withBackground;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'OfisSaati logosu',
      image: true,
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: _ClockPainter(withBackground)),
      ),
    );
  }
}

class _ClockPainter extends CustomPainter {
  const _ClockPainter(this.withBackground);

  final bool withBackground;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final s = size.shortestSide;

    // Kadran yarıçapı: zeminli çizimde dairenin %78'i; zeminsiz çizimde
    // tüm alan.
    final double r;
    if (withBackground) {
      final bg = Rect.fromCircle(center: c, radius: s / 2);
      canvas.drawCircle(
        c,
        s / 2,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.primaryLight, AppColors.primary],
          ).createShader(bg),
      );
      r = s * 0.39;
    } else {
      r = s / 2;
    }

    canvas.drawCircle(c, r, Paint()..color = Colors.white);

    Offset at(double deg, double len) {
      final a = deg * math.pi / 180;
      return c + Offset(len * math.sin(a), -len * math.cos(a));
    }

    final line = Paint()
      ..color = AppColors.primary
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < 12; i++) {
      final big = i % 3 == 0;
      canvas.drawLine(
        at(i * 30.0, r * (big ? 0.74 : 0.80)),
        at(i * 30.0, r * 0.88),
        line..strokeWidth = r * (big ? 0.067 : 0.036),
      );
    }

    canvas.drawLine(c, at(305, r * 0.48), line..strokeWidth = r * 0.10);
    canvas.drawLine(c, at(60, r * 0.66), line..strokeWidth = r * 0.079);

    canvas.drawCircle(c, r * 0.106, Paint()..color = AppColors.secondary);
    canvas.drawCircle(c, r * 0.042, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_ClockPainter old) => old.withBackground != withBackground;
}
