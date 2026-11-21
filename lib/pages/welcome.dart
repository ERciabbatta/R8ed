
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class Welcome extends StatelessWidget {
  const Welcome({super.key});

  static const _bg = Color(0xFF0B1A3A);
  static const _gold = Color(0xFFE6B84E);
  static const _goldLight = Color(0xFFF3D585);
  static const _cover = Color(0xFF14284F);
  static const _muted = Color(0xFFB4BED3);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const SizedBox(height: 24),
              _logo(),
              const SizedBox(height: 8),
              Text(
                'TALENT MEETS OPPORTUNITY',
                style: GoogleFonts.montserrat(
                  fontSize: 9,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 3,
                  color: _muted,
                ),
              ),
              Expanded(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: SizedBox(
                      width: 300,
                      height: 300,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CustomPaint(
                            size: const Size(300, 300),
                            painter: _GlobePainter(),
                          ),

                          // Orbita dietro la card
                          CustomPaint(
                            size: const Size(300, 300),
                            painter: _OrbitPainter(),
                          ),

                          // Card centrale
                          Transform.rotate(
                            angle: -0.12,
                            child: _passport(),
                          ),

                          // Orbita davanti alla card
                          CustomPaint(
                            size: const Size(300, 300),
                            painter: _OrbitFrontPainter(),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Il tuo Passaporto\ndelle Stelle',
                  textAlign: TextAlign.left,
                  style: GoogleFonts.montserrat(
                    fontSize: 28,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Talenti, opportunità e persone\nche fanno grande l\'ospitalità.',
                  style: GoogleFonts.montserrat(
                    fontSize: 14,
                    height: 1.4,
                    color: _muted,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              _roleButton(
                context,
                label: 'Lavoratore',
                icon: Icons.person_outline_rounded,
                background: _gold,
                foreground: _bg,
                route: '/register_worker',
              ),
              const SizedBox(height: 12),
              _roleButton(
                context,
                label: 'Datore di lavoro',
                icon: Icons.apartment_rounded,
                background: Colors.white,
                foreground: _bg,
                route: '/register_employer',
              ),
              const SizedBox(height: 12),
              _roleButton(
                context,
                label: 'Cliente',
                icon: Icons.groups_outlined,
                background: const Color(0xFF1B2D50),
                foreground: Colors.white,
                route: '/register_client',
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Hai già un account?',
                    style: GoogleFonts.montserrat(
                      fontSize: 13,
                      color: _muted,
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pushNamed(context, '/login'),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(0, 40),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      'Accedi',
                      style: GoogleFonts.montserrat(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: _gold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _logo() {
    final base = GoogleFonts.montserrat(
      fontSize: 52,
      fontWeight: FontWeight.w800,
      color: Colors.white,
      height: 1,
    );

    return RichText(
      text: TextSpan(
        style: base,
        children: [
          const TextSpan(text: 'R'),
          TextSpan(text: '8', style: base.copyWith(color: _gold)),
          const TextSpan(text: 'ed'),
        ],
      ),
    );
  }

  Widget _passport() {
    return Container(
      width: 170,
      height: 220,
      decoration: BoxDecoration(
        color: _cover,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFF2A4278),
          width: 1.5,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 24,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        children: [
          const SizedBox(height: 30),
          Text(
            'R8ed',
            style: GoogleFonts.montserrat(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: _goldLight,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'PASSAPORTO\nDELLE STELLE',
            textAlign: TextAlign.center,
            style: GoogleFonts.montserrat(
              fontSize: 10,
              height: 1.4,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.5,
              color: _gold,
            ),
          ),
          const Spacer(),
          CustomPaint(
            size: const Size(60, 60),
            painter: _StarPainter(),
          ),
          const SizedBox(height: 28),
        ],
      ),
    );
  }

  Widget _roleButton(
      BuildContext context, {
        required String label,
        required IconData icon,
        required Color background,
        required Color foreground,
        required String route,
      }) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: () => Navigator.pushNamed(context, route),
        style: ElevatedButton.styleFrom(
          backgroundColor: background,
          foregroundColor: foreground,
          elevation: 0,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 22, color: foreground),
            const SizedBox(width: 18),
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.montserrat(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: foreground,
                ),
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 24,
              color: foreground,
            ),
          ],
        ),
      ),
    );
  }
}

class _GlobePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width * 0.42;

    final fill = Paint()
      ..shader = RadialGradient(
        colors: const [
          Color(0x331F3D7A),
          Color(0x00102450),
        ],
      ).createShader(Rect.fromCircle(center: c, radius: r));

    canvas.drawCircle(c, r, fill);

    final line = Paint()
      ..color = const Color(0x221F6FCC)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    canvas.drawCircle(c, r, line);

    canvas.drawOval(
      Rect.fromCenter(
        center: c,
        width: r * 1.2,
        height: r * 2,
      ),
      line,
    );

    canvas.drawOval(
      Rect.fromCenter(
        center: c,
        width: r * 0.5,
        height: r * 2,
      ),
      line,
    );

    canvas.drawLine(
      Offset(c.dx - r, c.dy),
      Offset(c.dx + r, c.dy),
      line,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _OrbitPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);

    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(-0.38);

    final rect = Rect.fromCenter(
      center: Offset.zero,
      width: size.width * 1.05,
      height: size.height * 0.36,
    );

    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..maskFilter = const MaskFilter.blur(
        BlurStyle.normal,
        6,
      )
      ..shader = const SweepGradient(
        colors: [
          Color(0x00E6B84E),
          Color(0x88E6B84E),
          Color(0xFFF3D585),
          Color(0x00E6B84E),
        ],
        stops: [0.0, 0.45, 0.75, 1.0],
      ).createShader(rect);

    canvas.drawOval(rect, glow);

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..shader = const SweepGradient(
        colors: [
          Color(0x00E6B84E),
          Color(0xAAE6B84E),
          Color(0xFFFFE9A8),
          Color(0x00E6B84E),
        ],
        stops: [0.0, 0.45, 0.75, 1.0],
      ).createShader(rect);

    canvas.drawOval(rect, stroke);

    final tip = Offset(rect.width / 2, 0);

    canvas.drawCircle(
      tip,
      2.5,
      Paint()..color = const Color(0xFFFFF2C4),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _OrbitFrontPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);

    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(-0.38);

    final rect = Rect.fromCenter(
      center: Offset.zero,
      width: size.width * 1.05,
      height: size.height * 0.36,
    );

    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..maskFilter = const MaskFilter.blur(
        BlurStyle.normal,
        6,
      )
      ..shader = const SweepGradient(
        colors: [
          Color(0x00E6B84E),
          Color(0x88E6B84E),
          Color(0xFFF3D585),
          Color(0x00E6B84E),
        ],
        stops: [0.0, 0.45, 0.75, 1.0],
      ).createShader(rect);

    canvas.drawArc(rect, 0, math.pi, false, glow);

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..shader = const SweepGradient(
        colors: [
          Color(0x00E6B84E),
          Color(0xAAE6B84E),
          Color(0xFFFFE9A8),
          Color(0x00E6B84E),
        ],
        stops: [0.0, 0.45, 0.75, 1.0],
      ).createShader(rect);

    canvas.drawArc(rect, 0, math.pi, false, stroke);

    final tip = Offset(rect.width / 2, 0);

    canvas.drawCircle(
      tip,
      2.5,
      Paint()..color = const Color(0xFFFFF2C4),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _StarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final outer = size.width / 2;
    final inner = outer * 0.48;
    final path = Path();

    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? outer : inner;
      final a = -math.pi / 2 + i * math.pi / 5;

      final p = Offset(
        c.dx + r * math.cos(a),
        c.dy + r * math.sin(a),
      );

      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }

    path.close();

    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFFFFE9A8),
          Color(0xFFD9A441),
        ],
      ).createShader(Offset.zero & size);

    canvas.drawPath(path, paint);

    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 2
      ..color = const Color(0xFFB88628);

    canvas.drawPath(path, edge);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
