import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class RegisterEmployer extends StatefulWidget {
  final Map<String, dynamic> userData;

  const RegisterEmployer({super.key, required this.userData});

  @override
  State<RegisterEmployer> createState() => _RegisterEmployerState();
}

class _RegisterEmployerState extends State<RegisterEmployer> {
  final _companyController = TextEditingController();
  final _vatController = TextEditingController();
  final _addressController = TextEditingController();
  bool _anonymous = false;

  static const _bg = Color(0xFFF4F7F5);
  static const _green = Color(0xFF1F6F5C);
  static const _dark = Color(0xFF14201C);
  static const _grey = Color(0xFF5C6B66);
  static const _line = Color(0xFFDDE5E1);

  @override
  void dispose() {
    _companyController.dispose();
    _vatController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Map<String, dynamic> _buildPayload() {
    return {
      'user': widget.userData,
      'employer': {
        'compagnia': _companyController.text.trim(),
        'vat_number': _vatController.text.trim(),
        'indirizzo': _addressController.text.trim(),
        'anonimo': _anonymous,
      },
    };
  }

  Future<void> _submit() async {
    final payload = _buildPayload();
    debugPrint(payload.toString());
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    TextInputType? keyboardType,
    TextCapitalization textCapitalization = TextCapitalization.none,
  }) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: _line, width: 1.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.montserrat(fontSize: 12, color: _grey),
          ),
          TextField(
            controller: controller,
            keyboardType: keyboardType,
            textCapitalization: textCapitalization,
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
    );
  }

  Widget _anonymousSwitch() {
    return Container(
      padding: const EdgeInsets.only(bottom: 8),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: _line, width: 1.5)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Annuncio anonimo',
                  style: GoogleFonts.montserrat(fontSize: 15, color: _dark),
                ),
                const SizedBox(height: 2),
                Text(
                  'Nascondi il nome dell\'azienda negli annunci',
                  style: GoogleFonts.montserrat(fontSize: 12, color: _grey),
                ),
              ],
            ),
          ),
          Switch(
            value: _anonymous,
            onChanged: (value) => setState(() => _anonymous = value),
            thumbColor: const WidgetStatePropertyAll(Colors.white),
            trackColor: WidgetStateProperty.resolveWith(
                  (states) =>
              states.contains(WidgetState.selected) ? _green : _line,
            ),
            trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
          ),
        ],
      ),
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
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                        child: SizedBox(
                          width: double.infinity,
                          height: 150,
                          child: CustomPaint(painter: _StartPainter()),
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
                                    'Registra la tua azienda',
                                    style: GoogleFonts.montserrat(
                                      fontSize: 28,
                                      fontWeight: FontWeight.w700,
                                      color: _dark,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Ultimo passo, poi sei pronto a pubblicare.',
                                    style: GoogleFonts.montserrat(
                                      fontSize: 14,
                                      height: 1.4,
                                      color: _grey,
                                    ),
                                  ),
                                  const SizedBox(height: 24),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _field(
                                          label: 'Compagnia',
                                          controller: _companyController,
                                          keyboardType: TextInputType.name,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: _field(
                                          label: 'Partita IVA',
                                          controller: _vatController,
                                          textCapitalization:
                                          TextCapitalization.characters,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 18),
                                  _field(
                                    label: 'Indirizzo',
                                    controller: _addressController,
                                    keyboardType: TextInputType.streetAddress,
                                  ),
                                  const SizedBox(height: 18),
                                  _anonymousSwitch(),
                                  const Spacer(),
                                  const SizedBox(height: 28),
                                  SizedBox(
                                    width: double.infinity,
                                    height: 54,
                                    child: ElevatedButton(
                                      onPressed: _submit,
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
                                        'Registrati',
                                        style: GoogleFonts.montserrat(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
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
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _StartPainter extends CustomPainter {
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
    final origin = Offset(w * 0.4, h * 0.88);

    final ends = [0.0, 0.17, 0.33, 0.5, 0.67, 0.83, 1.0];
    for (var i = 0; i < ends.length; i++) {
      final ex = w * ends[i];
      final strong = i == 2 || i == 3;
      final paint = Paint()
        ..color = Color.fromARGB(strong ? 90 : 50, 31, 111, 92)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1;
      final path = Path()
        ..moveTo(origin.dx, origin.dy)
        ..cubicTo(
          origin.dx + (ex - origin.dx) * 0.1,
          h * 0.5,
          ex,
          h * 0.6,
          ex,
          0,
        );
      canvas.drawPath(path, paint);
    }

    final halo = Paint()
      ..shader = RadialGradient(
        colors: [
          _gold.withValues(alpha: 0.18),
          _gold.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(center: origin, radius: 40));
    canvas.drawCircle(origin, 40, halo);

    _star(canvas, origin, 10, Paint()..color = _gold);
    _star(
      canvas,
      Offset(w * 0.67, h * 0.4),
      6,
      Paint()..color = _green.withValues(alpha: 0.6),
    );
    _star(
      canvas,
      Offset(w * 0.83, h * 0.2),
      4,
      Paint()..color = _green.withValues(alpha: 0.4),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}