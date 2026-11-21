import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../widgets/passport_hero.dart';

class Welcome extends StatelessWidget {
  const Welcome({super.key});

  static const _bg = Color(0xFF0B1A3A);
  static const _gold = Color(0xFFE6B84E);
  static const _muted = Color(0xFFB4BED3);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const SizedBox(height: 24),
              _logo(),
              const SizedBox(height: 8),
              Text(
                'TALENT MEETS OPPORTUNITY',
                style: GoogleFonts.montserrat(
                  fontSize: 9,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 3,
                  color: _muted,
                ),
              ),
              const Expanded(
                child: Center(
                  child: PassportHero(),
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Il tuo Passaporto\ndelle Stelle',
                  textAlign: TextAlign.left,
                  style: GoogleFonts.montserrat(
                    fontSize: 28,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Talenti, opportunità e persone\nche fanno grande l\'ospitalità.',
                  style: GoogleFonts.montserrat(
                    fontSize: 14,
                    height: 1.4,
                    color: _muted,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              _roleButton(
                context,
                label: 'Lavoratore',
                icon: Icons.person_outline_rounded,
                background: _gold,
                foreground: _bg,
                route: '/register_worker',
              ),
              const SizedBox(height: 12),
              _roleButton(
                context,
                label: 'Datore di lavoro',
                icon: Icons.apartment_rounded,
                background: Colors.white,
                foreground: _bg,
                route: '/register_employer',
              ),
              const SizedBox(height: 12),
              _roleButton(
                context,
                label: 'Cliente',
                icon: Icons.groups_outlined,
                background: const Color(0xFF1B2D50),
                foreground: Colors.white,
                route: '/register_client',
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Hai già un account?',
                    style: GoogleFonts.montserrat(
                      fontSize: 13,
                      color: _muted,
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pushNamed(context, '/login'),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(0, 40),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      'Accedi',
                      style: GoogleFonts.montserrat(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: _gold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _logo() {
    final base = GoogleFonts.montserrat(
      fontSize: 52,
      fontWeight: FontWeight.w800,
      color: Colors.white,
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

  Widget _roleButton(
      BuildContext context, {
        required String label,
        required IconData icon,
        required Color background,
        required Color foreground,
        required String route,
      }) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: () => Navigator.pushNamed(context, route),
        style: ElevatedButton.styleFrom(
          backgroundColor: background,
          foregroundColor: foreground,
          elevation: 0,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 22, color: foreground),
            const SizedBox(width: 18),
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.montserrat(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: foreground,
                ),
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 24,
              color: foreground,
            ),
          ],
        ),
      ),
    );
  }
}