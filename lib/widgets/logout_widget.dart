import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'authService.dart';

class LogoutWidget extends StatelessWidget {
  const LogoutWidget({super.key});

  static const _grey = Color(0xFF7A8499);

  Future<void> _logout(BuildContext context) async {
    final navigator = Navigator.of(context);
    await AuthService().logout();
    if (context.mounted) {
      navigator.popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: () => _logout(context),
      style: TextButton.styleFrom(foregroundColor: _grey),
      icon: const Icon(Icons.logout_rounded, size: 18),
      label: Text(
        'Esci',
        style: GoogleFonts.montserrat(
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
