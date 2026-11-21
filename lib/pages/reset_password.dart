import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/widgets/authService.dart';

class ResetPassword extends StatefulWidget {
  /// Email già scritta nella schermata di login (opzionale).
  final String? initialEmail;

  const ResetPassword({super.key, this.initialEmail});

  @override
  State<ResetPassword> createState() => _ResetPasswordState();
}

class _ResetPasswordState extends State<ResetPassword> {
  static const _bg = Color(0xFFF4F5F8);
  static const _navy = Color(0xFF0B1A3A);
  static const _gold = Color(0xFFE6B84E);
  static const _grey = Color(0xFF7A8499);
  static const _line = Color(0xFFE3E6EE);
  static const _cooldownSeconds = 30;

  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  late final TextEditingController _emailController;
  Timer? _timer;
  bool _loading = false;
  bool _sent = false;
  String? _error;
  int _cooldown = 0;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail ?? '');
  }

  @override
  void dispose() {
    _timer?.cancel();
    _emailController.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _cooldown = _cooldownSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _cooldown--);
      if (_cooldown <= 0) t.cancel();
    });
  }

  Future<void> _send() async {
    FocusScope.of(context).unfocus();
    final email = _emailController.text.trim();

    if (email.isEmpty) {
      setState(() => _error = 'Inserisci la tua email');
      return;
    }
    if (!_emailRegex.hasMatch(email)) {
      setState(() => _error = 'Inserisci un\'email valida');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await AuthService().resetPassword(email);
      if (!mounted) return;
      setState(() => _sent = true);
      _startCooldown();
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = AuthService.errorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _editEmail() {
    _timer?.cancel();
    setState(() {
      _sent = false;
      _cooldown = 0;
      _error = null;
    });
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

  Widget _primaryButton({
    required String label,
    required VoidCallback? onPressed,
    bool loading = false,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: _gold,
          foregroundColor: _navy,
          disabledBackgroundColor: _gold.withValues(alpha: 0.5),
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: loading
            ? const SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: _navy,
          ),
        )
            : Text(
          label,
          style: GoogleFonts.montserrat(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: _navy,
          ),
        ),
      ),
    );
  }

  Widget _form() {
    return Column(
      key: const ValueKey('form'),
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: _gold.withValues(alpha: 0.18),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.lock_reset_rounded, color: _navy, size: 34),
        ),
        const SizedBox(height: 24),
        Text(
          'Password dimenticata?',
          textAlign: TextAlign.center,
          style: GoogleFonts.montserrat(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: _navy,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Inserisci l\'email del tuo account: ti invieremo\nun link per scegliere una nuova password.',
          textAlign: TextAlign.center,
          style: GoogleFonts.montserrat(
            fontSize: 12,
            height: 1.4,
            color: _grey,
          ),
        ),
        const SizedBox(height: 28),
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
          child: TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.email],
            onSubmitted: (_) => _loading ? null : _send(),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            cursorColor: _navy,
            style: GoogleFonts.montserrat(fontSize: 14, color: _navy),
            decoration: InputDecoration(
              hintText: 'Email',
              hintStyle: GoogleFonts.montserrat(fontSize: 14, color: _grey),
              prefixIcon: const Icon(
                Icons.mail_outline_rounded,
                color: _navy,
                size: 20,
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 16),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color: _error != null ? Colors.red.shade400 : _line,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color: _error != null ? Colors.red.shade400 : _navy,
                  width: 1.5,
                ),
              ),
            ),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(left: 6),
              child: Text(
                _error!,
                style: GoogleFonts.montserrat(
                  fontSize: 12,
                  color: Colors.red.shade600,
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 24),
        _primaryButton(
          label: 'Invia link',
          onPressed: _loading ? null : _send,
          loading: _loading,
        ),
      ],
    );
  }

  Widget _confirmation() {
    final email = _emailController.text.trim();
    final canResend = _cooldown <= 0 && !_loading;
    return Column(
      key: const ValueKey('sent'),
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: _gold.withValues(alpha: 0.18),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.mark_email_read_outlined,
            color: _navy,
            size: 34,
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'Controlla la tua email',
          textAlign: TextAlign.center,
          style: GoogleFonts.montserrat(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: _navy,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Se esiste un account associato a\n$email\nriceverai a breve un link per reimpostare la password.',
          textAlign: TextAlign.center,
          style: GoogleFonts.montserrat(
            fontSize: 12,
            height: 1.5,
            color: _grey,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Non la vedi? Controlla anche la cartella spam.',
          textAlign: TextAlign.center,
          style: GoogleFonts.montserrat(fontSize: 11, color: _grey),
        ),
        const SizedBox(height: 28),
        _primaryButton(
          label: 'Torna al login',
          onPressed: () => Navigator.pop(context),
        ),
        const SizedBox(height: 14),
        TextButton(
          onPressed: canResend ? _send : null,
          child: Text(
            canResend ? 'Invia di nuovo' : 'Invia di nuovo tra ${_cooldown}s',
            style: GoogleFonts.montserrat(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: canResend ? _navy : _grey,
            ),
          ),
        ),
        TextButton(
          onPressed: _editEmail,
          child: Text(
            'Cambia email',
            style: GoogleFonts.montserrat(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: _navy,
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
              const SizedBox(height: 40),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: _sent ? _confirmation() : _form(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}