import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/theme/app_theme.dart';

class AppFilterChips extends StatelessWidget {
  const AppFilterChips({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.badges = const {},
    this.counts = const {},
    this.onDark = false,
  });

  final List<String> options;
  final String selected;
  final ValueChanged<String> onChanged;
  final Map<String, int> badges;
  final Map<String, int> counts;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
        child: Row(
          children: [
            for (final option in options) ...[
              FilterChip(
                selected: option == selected,
                showCheckmark: false,
                onSelected: (_) => onChanged(option),
                backgroundColor: onDark
                    ? const Color(0xFF1B2D50)
                    : Colors.white,
                selectedColor: R8Colors.gold,
                side: BorderSide(
                  color: option == selected
                      ? R8Colors.gold
                      : onDark
                      ? const Color(0xFF445574)
                      : R8Colors.border,
                ),
                labelPadding: const EdgeInsets.symmetric(horizontal: 2),
                label: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      counts.containsKey(option)
                          ? '$option (${counts[option]})'
                          : option,
                    ),
                    if ((badges[option] ?? 0) > 0) ...[
                      const SizedBox(width: 8),
                      Container(
                        constraints: const BoxConstraints(minWidth: 20),
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        decoration: BoxDecoration(
                          color: option == selected
                              ? R8Colors.navy
                              : R8Colors.error,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          (badges[option] ?? 0) > 9
                              ? '9+'
                              : '${badges[option]}',
                          style: GoogleFonts.montserrat(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                labelStyle: GoogleFonts.montserrat(
                  color: option == selected
                      ? R8Colors.navy
                      : onDark
                      ? Colors.white
                      : R8Colors.navy,
                  fontSize: 12,
                  fontWeight: option == selected
                      ? FontWeight.w800
                      : FontWeight.w600,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              const SizedBox(width: 8),
            ],
          ],
        ),
      ),
    );
  }
}
