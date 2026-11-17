import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Reusable statistic card component
class R8edStatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final num? value;
  final VoidCallback onTap;
  final bool info; // show info icon instead of arrow

  const R8edStatCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    this.info = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final v = value;

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: BorderRadius.circular(18),
            boxShadow: const [
              BoxShadow(
                color: Color(0x14000000),
                blurRadius: 20,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: const Color(0xFFE6B84E), size: 30),
              const SizedBox(height: 12),
              Text(
                label,
                style: GoogleFonts.montserrat(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    v == null ? '–' : '${v.toInt()}',
                    style: GoogleFonts.montserrat(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: colorScheme.onSurface,
                      height: 1.1,
                    ),
                  ),
                  Icon(
                    info
                        ? Icons.info_outline_rounded
                        : Icons.chevron_right_rounded,
                    color: colorScheme.onSurface,
                    size: info ? 20 : 22,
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