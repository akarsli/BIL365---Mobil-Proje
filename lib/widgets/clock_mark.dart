import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Uygulama ikonundaki saat logosu.
///
/// [withBackground] true ise kadran, ikondaki gibi lacivert degrade bir
/// dairenin içinde çizilir; false ise yalnızca beyaz kadran çizilir
/// (zaten lacivert olan zeminler için).
///
/// [live] false ise ikondaki gibi 10:10'u gösterir. true ise tasarım aynı
/// kalır, yalnızca akrep, yelkovan ve saniye ibresi gerçek saati gösterir.
class ClockMark extends StatefulWidget {
  const ClockMark({
    super.key,
    this.size = 80,
    this.withBackground = true,
    this.live = false,
  });

  final double size;
  final bool withBackground;
  final bool live;

  @override
  State<ClockMark> createState() => _ClockMarkState();
}

class _ClockMarkState extends State<ClockMark> {
  Timer? _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    if (widget.live) _scheduleNextSecond();
  }

  @override
  void didUpdateWidget(ClockMark old) {
    super.didUpdateWidget(old);
    if (widget.live && !old.live) {
      _now = DateTime.now();
      _scheduleNextSecond();
    }
    if (!widget.live && old.live) _timer?.cancel();
  }

  // İbreler her saniyenin başında, gerçek saatle aynı anda ilerler.
  // Sürekli kare çizen bir animasyon yerine saniyede bir zamanlayıcı
  // kullanılır; ekran saniyede yalnızca bir kez yeniden çizilir.
  void _scheduleNextSecond() {
    _timer?.cancel();
    final now = DateTime.now();
    _timer = Timer(Duration(milliseconds: 1000 - now.millisecond), () {
      if (!mounted) return;
      setState(() => _now = DateTime.now());
      _scheduleNextSecond();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  _Hands get _hands {
    // İkondaki 10:10 görünümü.
    if (!widget.live) return const _Hands(305, 60, null);
    final t = _now;
    return _Hands(
      ((t.hour % 12) + t.minute / 60 + t.second / 3600) * 30,
      (t.minute + t.second / 60) * 6,
      t.second * 6.0,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'OfisSaati logosu',
      image: true,
      child: SizedBox.square(
        dimension: widget.size,
        child: CustomPaint(painter: _ClockPainter(widget.withBackground, _hands)),
      ),
    );
  }
}

/// İbre açıları: derece cinsinden, 12 yönünden saat yönünde.
class _Hands {
  const _Hands(this.hour, this.minute, this.second);

  final double hour;
  final double minute;
  final double? second;

  @override
  bool operator ==(Object other) =>
      other is _Hands &&
      other.hour == hour &&
      other.minute == minute &&
      other.second == second;

  @override
  int get hashCode => Object.hash(hour, minute, second);
}

class _ClockPainter extends CustomPainter {
  const _ClockPainter(this.withBackground, this.hands);

  final bool withBackground;
  final _Hands hands;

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

    canvas.drawLine(c, at(hands.hour, r * 0.48), line..strokeWidth = r * 0.10);
    canvas.drawLine(
        c, at(hands.minute, r * 0.66), line..strokeWidth = r * 0.079);

    final second = hands.second;
    if (second != null) {
      canvas.drawLine(
        at(second + 180, r * 0.16),
        at(second, r * 0.80),
        Paint()
          ..color = AppColors.secondary
          ..strokeWidth = r * 0.032
          ..strokeCap = StrokeCap.round,
      );
    }

    canvas.drawCircle(c, r * 0.106, Paint()..color = AppColors.secondary);
    canvas.drawCircle(c, r * 0.042, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_ClockPainter old) =>
      old.withBackground != withBackground || old.hands != hands;
}
