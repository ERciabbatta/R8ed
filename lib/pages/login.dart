import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/widgets/authService.dart';
import 'employer/home_employer.dart';
import 'worker/home_worker.dart';

class Login extends StatefulWidget {
  const Login({super.key});

  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  static const _usersCollection = 'users';

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscure = true;
  bool _loading = false;

  static const _bg = Color(0xFFF4F5F8);
  static const _navy = Color(0xFF0B1A3A);
  static const _gold = Color(0xFFE6B84E);
  static const _grey = Color(0xFF7A8499);
  static const _line = Color(0xFFE3E6EE);

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _login() async {
    FocusScope.of(context).unfocus();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      _showMessage('Inserisci email e password');
      return;
    }

    setState(() => _loading = true);
    try {
      await AuthService().login(email: email, password: password);
      final uid = FirebaseAuth.instance.currentUser?.uid;
      String? role;
      if (uid != null) {
        final doc = await FirebaseFirestore.instance
            .collection(_usersCollection)
            .doc(uid)
            .get();
        role = doc.data()?['role'] as String?;
      }
      if (!mounted) return;

      Widget? destination;
      if (role == 'worker') {
        destination = const HomeWorker();
      } else if (role == 'employer') {
        destination = const HomeEmployer();
      }

      if (destination == null) {
        await FirebaseAuth.instance.signOut();
        if (!mounted) return;
        _showMessage('Tipo di account non supportato');
        return;
      }

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => destination!),
            (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      _showMessage(AuthService.errorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resetPassword() async {
    FocusScope.of(context).unfocus();
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      _showMessage('Inserisci la tua email');
      return;
    }
    try {
      await AuthService().resetPassword(email);
      if (!mounted) return;
      _showMessage('Ti abbiamo inviato un\'email per reimpostare la password');
    } catch (e) {
      if (!mounted) return;
      _showMessage(AuthService.errorMessage(e));
    }
  }

  Widget _logo() {
    final base = GoogleFonts.montserrat(
      fontSize: 44,
      fontWeight: FontWeight.w800,
      color: _navy,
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

  Widget _field({
    required String hint,
    required IconData icon,
    required TextEditingController controller,
    bool password = false,
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: controller,
      obscureText: password && _obscure,
      keyboardType: keyboardType,
      cursorColor: _navy,
      style: GoogleFonts.montserrat(fontSize: 14, color: _navy),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.montserrat(fontSize: 14, color: _grey),
        prefixIcon: Icon(icon, color: _navy, size: 20),
        suffixIcon: password
            ? IconButton(
          onPressed: () => setState(() => _obscure = !_obscure),
          icon: Icon(
            _obscure
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
            color: _navy,
            size: 20,
          ),
        )
            : null,
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _navy, width: 1.5),
        ),
      ),
    );
  }

  Widget _footer() {
    return SizedBox(
      height: 230,
      width: double.infinity,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _AmbiencePainter()),
          ),
          Positioned(
            left: 36,
            top: 78,
            child: Text(
              'STESSA PASSIONE.\nPIÙ OPPORTUNITÀ.',
              style: GoogleFonts.montserrat(
                fontSize: 10,
                height: 1.7,
                fontWeight: FontWeight.w500,
                letterSpacing: 3,
                color: const Color(0xCCFFFFFF),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;
    return Scaffold(
      backgroundColor: _bg,
      body: Column(
        children: [
          Expanded(
            child: SafeArea(
              bottom: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Column(
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: IconButton(
                            onPressed: () => Navigator.pop(context),
                            padding: EdgeInsets.zero,
                            icon: const Icon(
                              Icons.arrow_back_rounded,
                              color: _navy,
                              size: 24,
                            ),
                          ),
                        ),
                        _logo(),
                      ],
                    ),
                    const SizedBox(height: 28),
                    Text(
                      'Bentornato',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.montserrat(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: _navy,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Accedi per continuare il tuo percorso\ncon R8ed.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.montserrat(
                        fontSize: 12,
                        height: 1.4,
                        color: _grey,
                      ),
                    ),
                    const SizedBox(height: 26),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x0F0B1A3A),
                            blurRadius: 20,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          _field(
                            hint: 'Email',
                            icon: Icons.mail_outline_rounded,
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                          ),
                          const SizedBox(height: 12),
                          _field(
                            hint: 'Password',
                            icon: Icons.lock_outline_rounded,
                            controller: _passwordController,
                            password: true,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Align(
                      alignment: Alignment.centerRight,
                      child: GestureDetector(
                        onTap: _resetPassword,
                        child: Text(
                          'Password dimenticata?',
                          style: GoogleFonts.montserrat(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _navy,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _loading ? null : _login,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _gold,
                          foregroundColor: _navy,
                          disabledBackgroundColor: _gold,
                          elevation: 0,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: _loading
                            ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: _navy,
                          ),
                        )
                            : Text(
                          'Accedi',
                          style: GoogleFonts.montserrat(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: _navy,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Reindirizzamento alla tua home',
                      style: GoogleFonts.montserrat(
                        fontSize: 11,
                        color: _grey,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (!keyboardOpen) _footer(),
        ],
      ),
    );
  }
}

class _AmbiencePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final wave = Path()
      ..moveTo(0, h * 0.2)
      ..cubicTo(w * 0.4, h * 0.34, w * 0.62, h * 0.02, w, h * 0.1)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    final bg = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF22345C), Color(0xFF0B1A3A), Color(0xFF070F24)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawPath(wave, bg);

    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = const Color(0x55FFFFFF);
    final edgePath = Path()
      ..moveTo(0, h * 0.2)
      ..cubicTo(w * 0.4, h * 0.34, w * 0.62, h * 0.02, w, h * 0.1);
    canvas.drawPath(edgePath, edge);

    final lights = [
      Offset(w * 0.55, h * 0.58),
      Offset(w * 0.68, h * 0.52),
      Offset(w * 0.8, h * 0.6),
      Offset(w * 0.9, h * 0.5),
      Offset(w * 0.74, h * 0.66),
    ];
    final radii = [5.0, 3.0, 4.0, 6.0, 2.5];
    for (var i = 0; i < lights.length; i++) {
      final p = Paint()
        ..color = const Color(0xFFE6B84E).withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
      canvas.drawCircle(lights[i], radii[i], p);
    }

    final lamp = Offset(w * 0.22, h * 0.7);
    final glow = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFE6B84E).withValues(alpha: 0.45),
          const Color(0xFFE6B84E).withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(center: lamp, radius: 80));
    canvas.drawCircle(lamp, 80, glow);

    final table = Rect.fromLTWH(0, h * 0.88, w, h * 0.12);
    canvas.drawRect(table, Paint()..color = const Color(0xFF0A1226));

    final stem = Paint()..color = const Color(0xFF8C6B2A);
    canvas.drawRect(
      Rect.fromLTRB(
        lamp.dx - 1.5,
        lamp.dy + 8,
        lamp.dx + 1.5,
        h * 0.9 - 3,
      ),
      stem,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(lamp.dx, h * 0.9), width: 28, height: 6),
      stem,
    );
    final shade = Path()
      ..moveTo(lamp.dx - 10, lamp.dy - 20)
      ..lineTo(lamp.dx + 10, lamp.dy - 20)
      ..lineTo(lamp.dx + 18, lamp.dy + 8)
      ..lineTo(lamp.dx - 18, lamp.dy + 8)
      ..close();
    canvas.drawPath(
      shade,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFF2C4), Color(0xFFE6B84E)],
        ).createShader(shade.getBounds()),
    );

    final glass = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0x88FFFFFF);
    final gx = w * 0.52;
    final gy = h * 0.8;
    final bowl = Path()
      ..moveTo(gx - 9, gy - 22)
      ..lineTo(gx + 9, gy - 22)
      ..quadraticBezierTo(gx + 9, gy, gx, gy)
      ..quadraticBezierTo(gx - 9, gy, gx - 9, gy - 22);
    canvas.drawPath(bowl, glass);
    canvas.drawLine(Offset(gx, gy), Offset(gx, gy + 14), glass);
    canvas.drawLine(Offset(gx - 8, gy + 14), Offset(gx + 8, gy + 14), glass);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}