import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Illustrazione "Passaporto delle Stelle": passaporto inclinato davanti a un
/// globo con orbite dorate, archi tratteggiati e stelline. Disegnata con
/// CustomPainter, quindi vettoriale e senza asset esterni.
class PassportHero extends StatelessWidget {
  const PassportHero({super.key});

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.contain,
      child: SizedBox(
        width: _PassportPainter.w,
        height: _PassportPainter.h,
        child: CustomPaint(painter: _PassportPainter()),
      ),
    );
  }
}

class _PassportPainter extends CustomPainter {
  static const double w = 740;
  static const double h = 650;

  static const _gold = Color(0xFFFFBB00);
  static const _blue = Color(0xFF3B8EDB);
  static const _globeLight = Color(0xFF3D9BEB);
  static const _globeDark = Color(0xFF2F7FCB);
  static const _land = Color(0xFF2B6CB0);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / w, size.height / h);

    _dashedArcs(canvas);
    _globe(canvas);
    _rings(canvas);
    _passport(canvas);
    _outerSparkles(canvas);
  }

  // ---------------------------------------------------------------- archi
  void _dashedArcs(Canvas canvas) {
    final paint = Paint()
      ..color = _blue
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;

    const center = Offset(420, 320);
    const r = 300.0;
    final rect = Rect.fromCircle(center: center, radius: r);

    double rad(double deg) => deg * math.pi / 180;

    _drawDashed(canvas, Path()..addArc(rect, rad(-125), rad(50)), paint);
    _drawDashed(canvas, Path()..addArc(rect, rad(55), rad(50)), paint);
  }

  void _drawDashed(
    Canvas canvas,
    Path path,
    Paint paint, {
    double dash = 16,
    double gap = 14,
  }) {
    for (final metric in path.computeMetrics()) {
      double d = 0;
      while (d < metric.length) {
        final end = math.min(d + dash, metric.length);
        canvas.drawPath(metric.extractPath(d, end), paint);
        d += dash + gap;
      }
    }
  }

  // ---------------------------------------------------------------- globo
  void _globe(Canvas canvas) {
    const c = Offset(457, 275);
    const r = 212.0;

    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: r)));

    canvas.drawCircle(c, r, Paint()..color = _globeDark);
    final light = Offset(c.dx - 24, c.dy);
    canvas.drawCircle(light, r, Paint()..color = _globeLight);

    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: light, radius: r)));
    final land = Paint()..color = _land;

    // Nord America (in alto a sinistra)
    canvas.drawPath(
      Path()
        ..moveTo(335, 105)
        ..quadraticBezierTo(380, 70, 440, 78)
        ..quadraticBezierTo(505, 90, 500, 110)
        ..quadraticBezierTo(470, 135, 440, 150)
        ..quadraticBezierTo(400, 175, 375, 165)
        ..quadraticBezierTo(340, 145, 335, 105)
        ..close(),
      land,
    );

    // Europa
    canvas.drawPath(
      Path()
        ..moveTo(420, 145)
        ..quadraticBezierTo(450, 115, 490, 122)
        ..quadraticBezierTo(540, 118, 575, 135)
        ..quadraticBezierTo(610, 150, 595, 175)
        ..quadraticBezierTo(580, 205, 535, 215)
        ..quadraticBezierTo(490, 222, 465, 200)
        ..quadraticBezierTo(430, 185, 420, 145)
        ..close(),
      land,
    );

    // Africa
    canvas.drawPath(
      Path()
        ..moveTo(468, 268)
        ..quadraticBezierTo(510, 235, 560, 238)
        ..quadraticBezierTo(620, 250, 650, 295)
        ..quadraticBezierTo(645, 335, 615, 365)
        ..quadraticBezierTo(595, 395, 560, 412)
        ..quadraticBezierTo(530, 400, 525, 350)
        ..quadraticBezierTo(515, 310, 480, 300)
        ..close(),
      land,
    );

    canvas.restore();
  }

  // ---------------------------------------------------------------- orbite
  void _rings(Canvas canvas) {
    final paint = Paint()
      ..color = _gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6;

    void ellipse(Offset c, double rx, double ry, double angle) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(angle);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2),
        paint,
      );
      canvas.restore();
    }

    // sale verso destra
    ellipse(const Offset(370, 310), 385, 100, -0.52);
    // scende verso destra
    ellipse(const Offset(447, 250), 345, 82, 0.69);
  }

  // ------------------------------------------------------------- passaporto
  void _passport(Canvas canvas) {
    const pw = 330.0;
    const ph = 467.0;
    const radius = Radius.circular(16);

    canvas.save();
    canvas.translate(25, 190);
    canvas.rotate(-0.251);

    final cover = RRect.fromRectAndRadius(
      const Rect.fromLTWH(0, 0, pw, ph),
      radius,
    );

    // pagine / spessore sul lato destro
    canvas.drawRRect(
      cover.shift(const Offset(12, 4)),
      Paint()..color = const Color(0xFF0F244D),
    );
    canvas.drawRRect(
      cover.shift(const Offset(7, 2)),
      Paint()..color = Colors.white,
    );

    // copertina
    canvas.drawRRect(
      cover,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(0, 0),
          const Offset(pw, ph),
          const [Color(0xFF213F74), Color(0xFF182F5C)],
        ),
    );

    // bordo sottile
    canvas.drawRRect(
      cover,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFF2B4B85),
    );

    // titolo
    final tp = TextPainter(
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: 'PASSAPORTO\nDELLE STELLE',
        style: GoogleFonts.montserrat(
          fontSize: 31,
          height: 1.15,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    )..layout(minWidth: pw);
    tp.paint(canvas, const Offset(0, 52));

    // emblema globo
    _emblem(canvas, const Offset(171, 250), 85);

    // chip
    final chip = RRect.fromRectAndRadius(
      Rect.fromCenter(center: const Offset(175, 404), width: 62, height: 42),
      const Radius.circular(9),
    );
    canvas.drawRRect(chip, Paint()..color = _gold);
    canvas.drawCircle(
      const Offset(175, 404),
      9,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = const Color(0xFF1B2D50),
    );
    canvas.drawLine(
      const Offset(144, 404),
      const Offset(166, 404),
      Paint()
        ..strokeWidth = 4
        ..color = const Color(0xFF1B2D50),
    );
    canvas.drawLine(
      const Offset(184, 404),
      const Offset(206, 404),
      Paint()
        ..strokeWidth = 4
        ..color = const Color(0xFF1B2D50),
    );

    // stelline sulla copertina
    _sparkle(canvas, const Offset(257, 178), 15, _gold);
    _sparkle(canvas, const Offset(226, 156), 8, _gold);
    _sparkle(canvas, const Offset(86, 328), 16, _gold);

    canvas.restore();
  }

  void _emblem(Canvas canvas, Offset c, double r) {
    final p = Paint()
      ..color = _blue
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(c, r, p);

    // meridiano ellittico + asse verticale
    canvas.drawOval(
      Rect.fromCenter(center: c, width: r * 0.95, height: r * 2),
      p,
    );
    canvas.drawLine(Offset(c.dx, c.dy - r), Offset(c.dx, c.dy + r), p);

    // equatore
    canvas.drawLine(Offset(c.dx - r, c.dy), Offset(c.dx + r, c.dy), p);

    // paralleli leggermente curvi
    final dx = r * 0.86;
    final dy = r * 0.5;
    canvas.drawPath(
      Path()
        ..moveTo(c.dx - dx, c.dy - dy)
        ..quadraticBezierTo(c.dx, c.dy - dy + 14, c.dx + dx, c.dy - dy),
      p,
    );
    canvas.drawPath(
      Path()
        ..moveTo(c.dx - dx, c.dy + dy)
        ..quadraticBezierTo(c.dx, c.dy + dy + 14, c.dx + dx, c.dy + dy),
      p,
    );
  }

  // ---------------------------------------------------------------- stelle
  void _outerSparkles(Canvas canvas) {
    _sparkle(canvas, const Offset(562, 35), 27, _gold);
    _sparkle(canvas, const Offset(723, 203), 14, _gold);
    _sparkle(canvas, const Offset(25, 402), 27, _gold);
    _sparkle(canvas, const Offset(592, 505), 17, _gold);
    _sparkle(canvas, const Offset(147, 100), 15, _blue);
  }

  void _sparkle(Canvas canvas, Offset c, double r, Color color) {
    final path = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
