import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/services/authService.dart';

class ResetPassword extends StatefulWidget {
  final String? initialEmail;

  const ResetPassword({super.key, this.initialEmail});

  @override
  State<ResetPassword> createState() => _ResetPasswordState();
}

class _ResetPasswordState extends State<ResetPassword> {
  static const _bg = Color(0xFFEFF2F9);
  static const _navy = Color(0xFF0B1A3A);
  static const _gold = Color(0xFFFFB800);
  static const _grey = Color(0xFF6B7385);
  static const _line = Color(0xFFA3A8BA);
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

  OutlineInputBorder _border(Color color, double width) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: color, width: width),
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

  Widget _primaryButton({
    required String label,
    required VoidCallback? onPressed,
    bool loading = false,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 58,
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
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: _navy,
          ),
        ),
      ),
    );
  }

  Widget _link(String label, VoidCallback? onTap, {bool enabled = true}) {
    return GestureDetector(
      onTap: onTap,
      child: Text(
        label,
        style: GoogleFonts.montserrat(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: enabled ? _navy : _grey,
          decoration: TextDecoration.underline,
        ),
      ),
    );
  }

  Widget _title(String title, [String? subtitle]) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.montserrat(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: _navy,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: GoogleFonts.montserrat(
              fontSize: 12.5,
              height: 1.4,
              color: _grey,
            ),
          ),
        ],
      ],
    );
  }

  Widget _form() {
    final hasError = _error != null;
    return Column(
      key: const ValueKey('form'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _title('Password dimenticata?'),
        const SizedBox(height: 22),
        _card(
          icon: Icons.lock_reset_rounded,
          title: 'Recupero password',
          children: [
            Text(
              'Inserisci l\'email del tuo account: ti invieremo un link per scegliere una nuova password.',
              style: GoogleFonts.montserrat(
                fontSize: 12.5,
                height: 1.4,
                color: _grey,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.email],
              onSubmitted: (_) => _loading ? null : _send(),
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              cursorColor: _navy,
              style: GoogleFonts.montserrat(fontSize: 15, color: _navy),
              decoration: InputDecoration(
                labelText: 'Email',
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
                hintText: 'Inserisci la tua email',
                hintStyle: GoogleFonts.montserrat(fontSize: 15, color: _navy),
                contentPadding:
                const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                enabledBorder: _border(
                  hasError ? Colors.red.shade400 : _line,
                  1.5,
                ),
                focusedBorder: _border(
                  hasError ? Colors.red.shade400 : _navy,
                  1.8,
                ),
              ),
            ),
          ],
        ),
        if (hasError) ...[
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.only(left: 6),
            child: Text(
              _error!,
              style: GoogleFonts.montserrat(
                fontSize: 12,
                color: Colors.red.shade600,
              ),
            ),
          ),
        ],
        const SizedBox(height: 18),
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
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _title(
          'Controlla la tua email',
          'Non la vedi? Controlla anche la cartella spam.',
        ),
        const SizedBox(height: 22),
        _card(
          icon: Icons.mark_email_read_rounded,
          title: 'Email inviata',
          subtitle: 'Link per reimpostare la password.',
          children: [
            Text(
              'Se esiste un account associato a $email riceverai a breve un link per reimpostare la password.',
              style: GoogleFonts.montserrat(
                fontSize: 13,
                height: 1.5,
                color: _navy,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        _primaryButton(
          label: 'Torna al login',
          onPressed: () => Navigator.pop(context),
        ),
        const SizedBox(height: 16),
        Center(
          child: _link(
            canResend ? 'Invia di nuovo' : 'Invia di nuovo tra ${_cooldown}s',
            canResend ? _send : null,
            enabled: canResend,
          ),
        ),
        const SizedBox(height: 12),
        Center(child: _link('Cambia email', _editEmail)),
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