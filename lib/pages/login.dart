import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:io' show Platform;

class Login extends StatefulWidget {
  const Login({super.key});

  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscure = true;

  static const _bg = Color(0xFFF4F7F5);
  static const _green = Color(0xFF1F6F5C);
  static const _dark = Color(0xFF14201C);
  static const _grey = Color(0xFF5C6B66);
  static const _line = Color(0xFFDDE5E1);

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    bool password = false,
    TextInputType? keyboardType,
  }) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: _line, width: 1.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.montserrat(fontSize: 12, color: _grey),
                ),
                TextField(
                  controller: controller,
                  obscureText: password && _obscure,
                  keyboardType: keyboardType,
                  cursorColor: _green,
                  style: GoogleFonts.montserrat(fontSize: 15, color: _dark),
                  decoration: const InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 8),
                  ),
                ),
              ],
            ),
          ),
          if (password)
            IconButton(
              onPressed: () => setState(() => _obscure = !_obscure),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              icon: Icon(
                _obscure
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: _grey,
                size: 22,
              ),
            ),
        ],
      ),
    );
  }

  Widget _socialButton({
    required Widget icon,
    required String label,
    required Color background,
    bool border = false,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: () {},
          customBorder: const CircleBorder(),
          child: Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: background,
              shape: BoxShape.circle,
              border: border ? Border.all(color: _line) : null,
            ),
            child: icon,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: GoogleFonts.montserrat(fontSize: 11, color: _grey),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 24, 0),
                        child: Row(
                          children: [
                            IconButton(
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(
                                Icons.arrow_back_ios_new,
                                color: _dark,
                                size: 18,
                              ),
                            ),
                            Text(
                              'Mise',
                              style: GoogleFonts.montserrat(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: _dark,
                              ),
                            ),
                            const Spacer(),
                            InkWell(
                              onTap: () => Navigator.pushReplacementNamed(
                                context,
                                '/register',
                              ),
                              child: Text(
                                'Registrati',
                                style: GoogleFonts.montserrat(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: _green,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                        child: SizedBox(
                          width: double.infinity,
                          height: 180,
                          child: CustomPaint(painter: _ReturnPainter()),
                        ),
                      ),
                      Expanded(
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
                                    'Bentornato',
                                    style: GoogleFonts.montserrat(
                                      fontSize: 28,
                                      fontWeight: FontWeight.w700,
                                      color: _dark,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Inserisci i tuoi dati per continuare.',
                                    style: GoogleFonts.montserrat(
                                      fontSize: 14,
                                      height: 1.4,
                                      color: _grey,
                                    ),
                                  ),
                                  const SizedBox(height: 28),
                                  _field(
                                    label: 'Email',
                                    controller: _emailController,
                                    keyboardType: TextInputType.emailAddress,
                                  ),
                                  const SizedBox(height: 18),
                                  _field(
                                    label: 'Password',
                                    controller: _passwordController,
                                    password: true,
                                  ),
                                  const SizedBox(height: 14),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: InkWell(
                                      onTap: () {},
                                      child: Text(
                                        'Password dimenticata?',
                                        style: GoogleFonts.montserrat(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                          color: _green,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 24),
                                  SizedBox(
                                    width: double.infinity,
                                    height: 54,
                                    child: ElevatedButton(
                                      onPressed: () {},
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: _green,
                                        foregroundColor: Colors.white,
                                        elevation: 0,
                                        shadowColor: Colors.transparent,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                          BorderRadius.circular(16),
                                        ),
                                      ),
                                      child: Text(
                                        'Accedi',
                                        style: GoogleFonts.montserrat(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 24),
                                  Row(
                                    children: [
                                      const Expanded(
                                        child: Divider(color: _line),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                        ),
                                        child: Text(
                                          'Oppure',
                                          style: GoogleFonts.montserrat(
                                            fontSize: 12,
                                            color: _grey,
                                          ),
                                        ),
                                      ),
                                      const Expanded(
                                        child: Divider(color: _line),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 20),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      _socialButton(
                                        label: 'Google',
                                        background: Colors.white,
                                        border: true,
                                        icon: Text(
                                          'G',
                                          style: GoogleFonts.montserrat(
                                            fontSize: 22,
                                            fontWeight: FontWeight.w700,
                                            color: const Color(0xFFEA4335),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 32),
                                      Platform.isAndroid
                                          ? _socialButton(
                                        label: 'Facebook',
                                        background:
                                        const Color(0xFF3B5998),
                                        icon: Text(
                                          'f',
                                          style: GoogleFonts.montserrat(
                                            fontSize: 24,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                      )
                                          : _socialButton(
                                        label: 'Apple',
                                        background: Colors.black,
                                        icon: const Icon(
                                          Icons.apple,
                                          color: Colors.white,
                                          size: 26,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ReturnPainter extends CustomPainter {
  static const _gold = Color(0xFFC8A45C);
  static const _green = Color(0xFF1F6F5C);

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
    final w = size.width;
    final h = size.height;
    final focal = Offset(w * 0.62, h * 0.38);

    final starts = [0.0, 0.14, 0.3, 0.44, 0.78, 0.9, 1.0];
    for (var i = 0; i < starts.length; i++) {
      final sx = w * starts[i];
      final side = sx < focal.dx ? -1.0 : 1.0;
      final strong = i == 3 || i == 4;
      final paint = Paint()
        ..color = Color.fromARGB(strong ? 90 : 50, 31, 111, 92)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1;
      final path = Path()
        ..moveTo(sx, h)
        ..cubicTo(
          sx,
          h * 0.55,
          focal.dx + side * w * 0.18,
          focal.dy + h * 0.28,
          focal.dx,
          focal.dy,
        );
      canvas.drawPath(path, paint);
    }

    final halo = Paint()
      ..shader = RadialGradient(
        colors: [
          _gold.withValues(alpha: 0.18),
          _gold.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(center: focal, radius: 48));
    canvas.drawCircle(focal, 48, halo);

    _star(canvas, focal, 14, Paint()..color = _gold);
    _star(
      canvas,
      Offset(w * 0.18, h * 0.72),
      6,
      Paint()..color = _green.withValues(alpha: 0.6),
    );
    _star(
      canvas,
      Offset(w * 0.88, h * 0.6),
      4,
      Paint()..color = _green.withValues(alpha: 0.4),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}