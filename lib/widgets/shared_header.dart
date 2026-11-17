import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Reusable header widget with logo, role label, and user initials badge
class R8edHeader extends StatelessWidget {
  final String? firstName;
  final String? lastName;
  final VoidCallback? onProfileTap;
  final String? areaLabel; // e.g. 'Area Datore' or null for worker version

  const R8edHeader({
    super.key,
    this.firstName,
    this.lastName,
    this.onProfileTap,
    this.areaLabel,
  });

  String _initials() {
    final first = firstName?.trim() ?? '';
    final last = lastName?.trim() ?? '';
    final a = first.isEmpty ? '' : first[0];
    final b = last.isEmpty ? '' : last[0];
    final value = '$a$b'.toUpperCase();
    return value.isEmpty ? '?' : value;
  }

  String _getGreeting() {
    final name = firstName?.trim() ?? '';
    return name.isEmpty ? 'Ciao!' : 'Ciao $name!';
  }

  String _getSubtitle() {
    if (areaLabel != null) {
      return 'ecco la situazione della tua azienda oggi.';
    }
    return 'Pronto a cogliere nuove opportunità?';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      color: colorScheme.surfaceContainerHighest,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 70),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _R8edLogo(
                  color: colorScheme.onSurface,
                  size: 26,
                ),
                const Spacer(),
                if (areaLabel != null) ...[
                  Text(
                    areaLabel!,
                    style: GoogleFonts.montserrat(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                GestureDetector(
                  onTap: onProfileTap,
                  child: Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE6B84E),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      _initials(),
                      style: GoogleFonts.montserrat(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              _getGreeting(),
              style: GoogleFonts.montserrat(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _getSubtitle(),
              style: GoogleFonts.montserrat(
                fontSize: 12,
                color: colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Sub-widget for the R8ed logo
class _R8edLogo extends StatelessWidget {
  final Color color;
  final double size;

  const _R8edLogo({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    final base = GoogleFonts.montserrat(
      fontSize: size,
      fontWeight: FontWeight.w800,
      color: color,
      height: 1,
    );
    return RichText(
      text: TextSpan(
        style: base,
        children: [
          const TextSpan(text: 'R'),
          TextSpan(
            text: '8',
            style: base.copyWith(color: const Color(0xFFE6B84E)),
          ),
          const TextSpan(text: 'ed'),
        ],
      ),
    );
  }
}