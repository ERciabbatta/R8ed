import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class Welcome extends StatelessWidget {
  const Welcome({super.key});

  static const _bg = Color(0xFFF4F7F5);
  static const _green = Color(0xFF1F6F5C);
  static const _dark = Color(0xFF14201C);
  static const _grey = Color(0xFF5C6B66);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: Column(
        children: [
          Expanded(
            flex: 55,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(32, 48, 32, 24),
              child: SizedBox.expand(
                child: CustomPaint(painter: _OrbitsPainter()),
              ),
            ),
          ),
          Expanded(
            flex: 45,
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Color(0x0A000000),
                    blurRadius: 24,
                    offset: Offset(0, -4),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(28, 28, 28, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'IL PASSAPORTO DEL MERITO',
                        style: GoogleFonts.montserrat(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 1.5,
                          color: _green,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Mise',
                        style: GoogleFonts.montserrat(
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                          color: _dark,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Il talento non si scrive, si dimostra. Crea il tuo profilo e fai parlare il campo.',
                        style: GoogleFonts.montserrat(
                          fontSize: 14,
                          height: 1.4,
                          color: _grey,
                        ),
                      ),
                      const Spacer(),
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.pushNamed(context, '/register');
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _green,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shadowColor: Colors.transparent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: Text(
                            'Crea il tuo profilo',
                            style: GoogleFonts.montserrat(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Center(
                        child: TextButton(
                          onPressed: () => Navigator.pushNamed(context, '/login'),
                          child: Text(
                            'Accedi al tuo account',
                            style: GoogleFonts.montserrat(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: _green,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OrbitsPainter extends CustomPainter {
  static const _lineColor = Color.fromARGB(50, 31, 111, 92);
  static const _starColor = Color(0xFFC8A45C);

  Path _curve(Size s, double startX, double endX, double c1y, double c2y) {
    return Path()
      ..moveTo(s.width * startX, s.height)
      ..cubicTo(
        s.width * startX,
        s.height * c1y,
        s.width * endX,
        s.height * c2y,
        s.width * endX,
        0,
      );
  }

  Offset _meet(Path a, Path b) {
    final pa = _sample(a);
    final pb = _sample(b);
    var best = double.infinity;
    var result = pa.first;
    for (final p in pa) {
      for (final q in pb) {
        final d = (p - q).distanceSquared;
        if (d < best) {
          best = d;
          result = (p + q) / 2;
        }
      }
    }
    return result;
  }

  List<Offset> _sample(Path path) {
    final points = <Offset>[];
    for (final m in path.computeMetrics()) {
      for (double d = 0; d <= m.length; d += 4) {
        points.add(m.getTangentForOffset(d)!.position);
      }
    }
    return points;
  }

  void _star(Canvas canvas, Offset c, double r, Paint paint) {
    final path = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = _lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    final fan = <Path>[];
    final cross = <Path>[];
    for (var i = 0; i < 4; i++) {
      final t = i / 3;
      final start = 0.3 + 0.4 * t;
      fan.add(_curve(size, start, t, 0.55, 0.45));
      cross.add(_curve(size, start, 1 - t, 0.65, 0.35));
    }

    for (final p in fan) {
      canvas.drawPath(p, line);
    }
    for (final p in cross) {
      canvas.drawPath(p, line);
    }

    final spots = [
      _meet(cross[0], fan[1]),
      _meet(cross[3], fan[1]),
      _meet(cross[0], fan[2]),
    ]..sort((a, b) => b.dy.compareTo(a.dy));

    final radii = [6.0, 10.0, 15.0];
    final fill = Paint()..color = _starColor;
    for (var i = 0; i < spots.length; i++) {
      _star(canvas, spots[i], radii[i], fill);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}