import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/services/job_service.dart';
import 'package:r8ed/pages/privacy_policy.dart';
import 'package:r8ed/pages/terms_and_condition.dart';
import 'package:r8ed/widgets/app_feedback.dart';
import 'package:r8ed/services/authService.dart';

class RegisterWorker extends StatefulWidget {
  const RegisterWorker({super.key});

  @override
  State<RegisterWorker> createState() => _RegisterWorkerState();
}

class _RegisterWorkerState extends State<RegisterWorker> {
  List<String> _roles = [];
  bool _loadingRoles = true;
  String? _role;
  DateTime? _birthDate;

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _birthController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  bool _acceptedTerms = false;

  static const _bg = Color(0xFFEFF2F9);
  static const _navy = Color(0xFF0B1A3A);
  static const _gold = Color(0xFFFFB800);
  static const _grey = Color(0xFF6B7385);
  static const _line = Color(0xFFA3A8BA);

  @override
  void initState() {
    super.initState();
    _loadRoles();
  }

  Future<void> _loadRoles() async {
    try {
      final roles = await JobService.fetchAvailableRoles();
      if (!mounted) return;
      setState(() {
        _roles = List<String>.from(roles);
        _loadingRoles = false;
      });
    } catch (e) {
      debugPrint('errore caricamento roles: $e');
      if (!mounted) return;
      setState(() => _loadingRoles = false);
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _birthController.dispose();
    _phoneController.dispose();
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
              primary: _navy,
              onPrimary: Colors.white,
              onSurface: _navy,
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

  void _showError(String message) {
    showAppFeedback(context, message, tone: AppFeedbackTone.error);
  }

  bool _validate() {
    if (_emailController.text.trim().isEmpty ||
        _passwordController.text.isEmpty) {
      _showError('Inserisci email e password');
      return false;
    }
    if (_firstNameController.text.trim().isEmpty ||
        _lastNameController.text.trim().isEmpty) {
      _showError('Inserisci nome e cognome');
      return false;
    }
    if (_birthDate == null) {
      _showError('Inserisci la data di nascita');
      return false;
    }
    if (_phoneController.text.trim().isEmpty) {
      _showError('Inserisci il numero di telefono');
      return false;
    }
    if (!_acceptedTerms) {
      _showError(
        'Accetta Termini e Condizioni e Privacy Policy per continuare',
      );
      return false;
    }
    return true;
  }

  Future<void> _register() async {
    FocusScope.of(context).unfocus();
    if (!_validate()) return;

    setState(() => _loading = true);
    try {
      await AuthService().registerWorker(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim(),
        phone: _phoneController.text.trim(),
        birthDate: _birthDate!,
      );
      await FirebaseAuth.instance.signOut();
      if (!mounted) return;
      showAppFeedback(
        context,
        'Registrazione completata. Ora puoi accedere.',
        tone: AppFeedbackTone.success,
      );
      Navigator.of(
        context,
      ).pushNamedAndRemoveUntil('/login', (route) => route.isFirst);
    } catch (e) {
      if (!mounted) return;
      _showError(AuthService.errorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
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
          TextSpan(
            text: '8',
            style: base.copyWith(color: _gold),
          ),
          const TextSpan(text: 'ed'),
        ],
      ),
    );
  }

  Widget _card({
    required IconData icon,
    required String title,
    String? subtitle,
    required List<Widget> children,
  }) {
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2, left: 4),
                child: Icon(icon, color: _navy, size: 26),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.montserrat(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: _navy,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle,
                        style: GoogleFonts.montserrat(
                          fontSize: 13,
                          color: _grey,
                        ),
                      ),
                  ],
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

  OutlineInputBorder _border(Color color, double width) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  Widget _field({
    required String label,
    required String hint,
    required TextEditingController controller,
    IconData? suffix,
    bool password = false,
    bool readOnly = false,
    VoidCallback? onTap,
    TextInputType? keyboardType,
  }) {
    Widget? suffixIcon;
    if (password) {
      suffixIcon = IconButton(
        onPressed: () => setState(() => _obscure = !_obscure),
        icon: Icon(
          _obscure ? Icons.visibility_off_rounded : Icons.visibility_rounded,
          color: _navy,
          size: 24,
        ),
      );
    } else if (suffix != null) {
      suffixIcon = Icon(suffix, color: _navy, size: 24);
    }

    return TextField(
      controller: controller,
      obscureText: password && _obscure,
      keyboardType: keyboardType,
      readOnly: readOnly,
      showCursor: !readOnly,
      onTap: onTap,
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
        suffixIcon: suffixIcon,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        enabledBorder: _border(_line, 1.5),
        focusedBorder: _border(_navy, 1.8),
      ),
    );
  }

  Widget _roleDropdown() {
    return DropdownButtonFormField<String>(
      initialValue: _roles.contains(_role) ? _role : null,
      isExpanded: true,
      dropdownColor: Colors.white,
      borderRadius: BorderRadius.circular(14),
      icon: const Icon(Icons.keyboard_arrow_down_rounded, color: _grey),
      style: GoogleFonts.montserrat(fontSize: 15, color: _navy),
      hint: Text(
        _loadingRoles ? 'Caricamento...' : 'Seleziona il tuo ruolo',
        style: GoogleFonts.montserrat(fontSize: 15, color: _grey),
      ),
      items: _roles
          .map(
            (role) => DropdownMenuItem<String>(
              value: role,
              child: Text(
                role,
                style: GoogleFonts.montserrat(fontSize: 15, color: _navy),
              ),
            ),
          )
          .toList(),
      onChanged: (value) => setState(() => _role = value),
      decoration: InputDecoration(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        enabledBorder: _border(_line, 1.5),
        focusedBorder: _border(_navy, 1.8),
      ),
    );
  }

  Widget _termsCheckbox() {
    final base = GoogleFonts.montserrat(
      fontSize: 13,
      height: 1.4,
      color: _navy,
    );
    final link = base.copyWith(
      fontWeight: FontWeight.w700,
      decoration: TextDecoration.underline,
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 26,
          height: 26,
          child: Checkbox(
            value: _acceptedTerms,
            onChanged: (value) {
              setState(() => _acceptedTerms = value ?? false);
            },
            activeColor: _navy,
            checkColor: Colors.white,
            side: const BorderSide(color: _grey, width: 1.8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(5),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Wrap(
              children: [
                Text('Ho letto e accetto i ', style: base),
                GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const TermsAndCondition(),
                    ),
                  ),
                  child: Text('Termini e Condizioni', style: link),
                ),
                Text(' e la ', style: base),
                GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const PrivacyPolicy()),
                  ),
                  child: Text('Privacy Policy', style: link),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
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
                'Crea il tuo profilo lavoratore',
                style: GoogleFonts.montserrat(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: _navy,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Inizia il tuo percorso nel mondo dell\'ospitalità e degli eventi.',
                style: GoogleFonts.montserrat(
                  fontSize: 12.5,
                  height: 1.4,
                  color: _grey,
                ),
              ),
              const SizedBox(height: 22),
              _card(
                icon: Icons.mail_rounded,
                title: 'Account',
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
              _card(
                icon: Icons.person_rounded,
                title: 'Dati Lavoratore',
                subtitle: 'Raccontaci di te.',
                children: [
                  _field(
                    label: 'Nome',
                    hint: 'Il tuo nome',
                    controller: _firstNameController,
                    keyboardType: TextInputType.name,
                  ),
                  const SizedBox(height: 14),
                  _field(
                    label: 'Cognome',
                    hint: 'Il tuo cognome',
                    controller: _lastNameController,
                    keyboardType: TextInputType.name,
                  ),
                  const SizedBox(height: 14),
                  _field(
                    label: 'Data di nascita',
                    hint: 'GG/MM/AAAA',
                    controller: _birthController,
                    suffix: Icons.event_rounded,
                    readOnly: true,
                    onTap: _pickBirthDate,
                  ),
                  const SizedBox(height: 14),
                  _field(
                    label: 'Numero di telefono',
                    hint: '+39 123 456 7890',
                    controller: _phoneController,
                    suffix: Icons.phone_rounded,
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Il tuo ruolo principale',
                    style: GoogleFonts.montserrat(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: _navy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _roleDropdown(),
                ],
              ),
              const SizedBox(height: 18),
              _termsCheckbox(),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 58,
                child: ElevatedButton(
                  onPressed: _loading ? null : _register,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _gold,
                    foregroundColor: _navy,
                    disabledBackgroundColor: _gold,
                    elevation: 0,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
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
                          'Crea account',
                          style: GoogleFonts.montserrat(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: _navy,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Hai già un account? ',
                    style: GoogleFonts.montserrat(fontSize: 14, color: _grey),
                  ),
                  GestureDetector(
                    onTap: () =>
                        Navigator.pushReplacementNamed(context, '/login'),
                    child: Text(
                      'Accedi',
                      style: GoogleFonts.montserrat(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: _navy,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
