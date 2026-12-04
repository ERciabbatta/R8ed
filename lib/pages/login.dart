import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/pages/reset_password.dart';
import 'package:r8ed/services/authService.dart';
import 'package:r8ed/widgets/app_feedback.dart';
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

  static const _bg = Color(0xFFEFF2F9);
  static const _navy = Color(0xFF0B1A3A);
  static const _gold = Color(0xFFFFB800);
  static const _grey = Color(0xFF6B7385);
  static const _line = Color(0xFFA3A8BA);

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    showAppFeedback(context, message, tone: AppFeedbackTone.error);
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

  void _resetPassword() {
    FocusScope.of(context).unfocus();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            ResetPassword(initialEmail: _emailController.text.trim()),
      ),
    );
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
          TextSpan(
            text: '8',
            style: base.copyWith(color: _gold),
          ),
          const TextSpan(text: 'ed'),
        ],
      ),
    );
  }

  OutlineInputBorder _border(Color color, double width) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  Widget _card({required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x140B1A3A),
            blurRadius: 18,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Padding(
                padding: EdgeInsets.only(left: 4),
                child: Icon(Icons.mail_rounded, color: _navy, size: 26),
              ),
              const SizedBox(width: 12),
              Text(
                'Account',
                style: GoogleFonts.montserrat(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: _navy,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }

  Widget _field({
    required String label,
    required String hint,
    required TextEditingController controller,
    bool password = false,
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: controller,
      obscureText: password && _obscure,
      keyboardType: keyboardType,
      cursorColor: _navy,
      style: GoogleFonts.montserrat(fontSize: 15, color: _navy),
      decoration: InputDecoration(
        labelText: label,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        labelStyle: GoogleFonts.montserrat(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: _navy,
        ),
        floatingLabelStyle: GoogleFonts.montserrat(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: _navy,
        ),
        hintText: hint,
        hintStyle: GoogleFonts.montserrat(fontSize: 15, color: _navy),
        suffixIcon: password
            ? IconButton(
                onPressed: () => setState(() => _obscure = !_obscure),
                icon: Icon(
                  _obscure
                      ? Icons.visibility_off_rounded
                      : Icons.visibility_rounded,
                  color: _navy,
                  size: 24,
                ),
              )
            : null,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        enabledBorder: _border(_line, 1.5),
        focusedBorder: _border(_navy, 1.8),
      ),
    );
  }

  Widget _footer() {
    return SizedBox(
      height: 230,
      width: double.infinity,
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: _AmbiencePainter())),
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
                  crossAxisAlignment: CrossAxisAlignment.start,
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
                              Icons.arrow_back_ios_new_rounded,
                              color: _navy,
                              size: 22,
                            ),
                          ),
                        ),
                        _logo(),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Text(
                      'Bentornato',
                      style: GoogleFonts.montserrat(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: _navy,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Accedi per continuare il tuo percorso con R8ed.',
                      style: GoogleFonts.montserrat(
                        fontSize: 12.5,
                        height: 1.4,
                        color: _grey,
                      ),
                    ),
                    const SizedBox(height: 22),
                    _card(
                      children: [
                        _field(
                          label: 'Email',
                          hint: 'Inserisci la tua email',
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                        ),
                        const SizedBox(height: 14),
                        _field(
                          label: 'Password',
                          hint: 'Inserisci la tua password',
                          controller: _passwordController,
                          password: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Align(
                      alignment: Alignment.centerRight,
                      child: GestureDetector(
                        onTap: _resetPassword,
                        child: Text(
                          'Password dimenticata?',
                          style: GoogleFonts.montserrat(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: _navy,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 58,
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
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: _navy,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: Text(
                        'Reindirizzamento alla tua home',
                        style: GoogleFonts.montserrat(
                          fontSize: 12,
                          color: _grey,
                        ),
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
        ..color = const Color(0xFFFFB800).withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
      canvas.drawCircle(lights[i], radii[i], p);
    }

    final lamp = Offset(w * 0.22, h * 0.7);
    final glow = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFFFB800).withValues(alpha: 0.45),
          const Color(0xFFFFB800).withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(center: lamp, radius: 80));
    canvas.drawCircle(lamp, 80, glow);

    final table = Rect.fromLTWH(0, h * 0.88, w, h * 0.12);
    canvas.drawRect(table, Paint()..color = const Color(0xFF0A1226));

    final stem = Paint()..color = const Color(0xFF8C6B2A);
    canvas.drawRect(
      Rect.fromLTRB(lamp.dx - 1.5, lamp.dy + 8, lamp.dx + 1.5, h * 0.9 - 3),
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
          colors: [Color(0xFFFFF2C4), Color(0xFFFFB800)],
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
