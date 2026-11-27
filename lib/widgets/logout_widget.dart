import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/pages/welcome.dart';
import '../services/authService.dart';

class LogoutWidget extends StatelessWidget {
  const LogoutWidget({super.key, this.rowStyle = false});

  static const _grey = Color(0xFF7A8499);
  static const _navy = Color(0xFF0B1A3A);

  final bool rowStyle;

  Future<void> _logout(BuildContext context) async {
    await AuthService().logout();
    if (context.mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const Welcome()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (rowStyle) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _logout(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                const Icon(Icons.logout_rounded, color: _navy, size: 20),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    'Esci',
                    style: GoogleFonts.montserrat(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: _navy,
                    ),
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: _grey,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      );
    }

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
