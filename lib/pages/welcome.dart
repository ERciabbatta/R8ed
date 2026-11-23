import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../widgets/passport_hero.dart';

class Welcome extends StatelessWidget {
  const Welcome({super.key});

  static const _bg = Color(0xFF0B1A3F);
  static const _gold = Color(0xFFFFBB00);
  static const _sheet = Color(0xFF12254F);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const SizedBox(height: 32),
              _logo(),
              const SizedBox(height: 10),
              Text(
                'LAVORO ON-CALL SUBITO',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const Expanded(
                child: Center(
                  child: PassportHero(),
                ),
              ),
              Text(
                'Il tuo passaporto\nper il lavoro on-call',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 30,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              Text(
                'Eventi e ospitalità\nin un click',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 30,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                  color: _gold,
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 64,
                child: ElevatedButton(
                  onPressed: () => _showRoles(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _gold,
                    foregroundColor: _bg,
                    elevation: 0,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    'Inizia ora',
                    style: GoogleFonts.inter(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: _bg,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Hai già un account?',
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      color: Colors.white,
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pushNamed(context, '/login'),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      minimumSize: const Size(0, 44),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      'Accedi',
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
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
    final base = GoogleFonts.inter(
      fontSize: 72,
      fontWeight: FontWeight.w800,
      letterSpacing: -2,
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

  /// "Inizia ora" apre la scelta del ruolo, così le tre registrazioni restano raggiungibili.
  void _showRoles(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: _sheet,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Come vuoi iniziare?',
                style: GoogleFonts.inter(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 20),
              _roleButton(
                context,
                sheetContext,
                label: 'Lavoratore',
                icon: Icons.person_outline_rounded,
                background: _gold,
                foreground: _bg,
                route: '/register_worker',
              ),
              const SizedBox(height: 12),
              _roleButton(
                context,
                sheetContext,
                label: 'Datore di lavoro',
                icon: Icons.apartment_rounded,
                background: Colors.white,
                foreground: _bg,
                route: '/register_employer',
              ),
              const SizedBox(height: 12),
              _roleButton(
                context,
                sheetContext,
                label: 'Cliente',
                icon: Icons.groups_outlined,
                background: const Color(0xFF1B2D50),
                foreground: Colors.white,
                route: '/register_client',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _roleButton(
      BuildContext context,
      BuildContext sheetContext, {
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
        onPressed: () {
          Navigator.pop(sheetContext);
          Navigator.pushNamed(context, route);
        },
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
                style: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: foreground,
                ),
              ),
            ),
            Icon(Icons.chevron_right_rounded, size: 24, color: foreground),
          ],
        ),
      ),
    );
  }
}