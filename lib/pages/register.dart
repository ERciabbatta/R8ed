import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:io' show Platform;
import 'register_employer.dart';

class Register extends StatefulWidget {
  const Register({super.key});

  @override
  State<Register> createState() => _RegisterState();
}

class _RegisterState extends State<Register> {
  List<String> accountType = ['Lavoratore', 'Datore', 'Cliente'];
  String? selectedType = 'Lavoratore';
  DateTime? _birthDate;

  final _nameController = TextEditingController();
  final _surnameController = TextEditingController();
  final _birthController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscure = true;

  static const _bg = Color(0xFFF4F7F5);
  static const _green = Color(0xFF1F6F5C);
  static const _dark = Color(0xFF14201C);
  static const _grey = Color(0xFF5C6B66);
  static const _line = Color(0xFFDDE5E1);

  bool get _isEmployer => selectedType == 'Datore';

  @override
  void dispose() {
    _nameController.dispose();
    _surnameController.dispose();
    _birthController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime d) {
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    return '$day/$month/${d.year}';
  }

  Future<void> _pickBirthDate() async {
    FocusScope.of(context).unfocus();
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(now.year - 18, now.month, now.day),
      firstDate: DateTime(1900),
      lastDate: now,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: _green,
              onPrimary: Colors.white,
              onSurface: _dark,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _birthDate = picked;
        _birthController.text = _formatDate(picked);
      });
    }
  }

  void _continueAsEmployer() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RegisterEmployer(
          userData: {
            'nome': _nameController.text.trim(),
            'cognome': _surnameController.text.trim(),
            'data_nascita': _birthDate,
            'telefono': _phoneController.text.trim(),
            'email': _emailController.text.trim(),
            'password': _passwordController.text,
            'ruolo': selectedType,
          },
        ),
      ),
    );
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    bool password = false,
    bool readOnly = false,
    VoidCallback? onTap,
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
                  readOnly: readOnly,
                  showCursor: !readOnly,
                  onTap: onTap,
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

  Widget _typeField() {
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: _line, width: 1.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Tipo di account',
            style: GoogleFonts.montserrat(fontSize: 12, color: _grey),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: selectedType,
                isExpanded: true,
                isDense: true,
                dropdownColor: Colors.white,
                borderRadius: BorderRadius.circular(12),
                icon: const Icon(
                  Icons.keyboard_arrow_down,
                  color: _grey,
                  size: 22,
                ),
                style: GoogleFonts.montserrat(fontSize: 15, color: _dark),
                items: accountType
                    .map(
                      (type) => DropdownMenuItem<String>(
                    value: type,
                    child: Text(
                      type,
                      style: GoogleFonts.montserrat(
                        fontSize: 15,
                        color: _dark,
                      ),
                    ),
                  ),
                )
                    .toList(),
                onChanged: (value) => setState(() => selectedType = value),
              ),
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
                                '/login',
                              ),
                              child: Text(
                                'Accedi',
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
                                    'Crea il tuo profilo',
                                    style: GoogleFonts.montserrat(
                                      fontSize: 28,
                                      fontWeight: FontWeight.w700,
                                      color: _dark,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Pochi dati, poi il campo parla per te.',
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
                                          label: 'Nome',
                                          controller: _nameController,
                                          keyboardType: TextInputType.name,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: _field(
                                          label: 'Cognome',
                                          controller: _surnameController,
                                          keyboardType: TextInputType.name,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 18),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _field(
                                          label: 'Data di nascita',
                                          controller: _birthController,
                                          readOnly: true,
                                          onTap: _pickBirthDate,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(child: _typeField()),
                                    ],
                                  ),
                                  const SizedBox(height: 18),
                                  _field(
                                    label: 'Numero di telefono',
                                    controller: _phoneController,
                                    keyboardType: TextInputType.phone,
                                  ),
                                  const SizedBox(height: 18),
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
                                  const SizedBox(height: 28),
                                  SizedBox(
                                    width: double.infinity,
                                    height: 54,
                                    child: ElevatedButton(
                                      onPressed:
                                      _isEmployer ? _continueAsEmployer : () {},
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
                                        _isEmployer ? 'Continua' : 'Registrati',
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