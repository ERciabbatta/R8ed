import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/theme/app_theme.dart';

enum AppFeedbackTone { neutral, success, error }

void showAppFeedback(
  BuildContext context,
  String message, {
  AppFeedbackTone tone = AppFeedbackTone.neutral,
  Duration? duration,
}) {
  final (color, icon) = switch (tone) {
    AppFeedbackTone.neutral => (R8Colors.navy, Icons.info_outline_rounded),
    AppFeedbackTone.success => (
      R8Colors.success,
      Icons.check_circle_outline_rounded,
    ),
    AppFeedbackTone.error => (R8Colors.error, Icons.error_outline_rounded),
  };

  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        backgroundColor: color,
        duration: duration ?? const Duration(seconds: 3),
        content: Row(
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: GoogleFonts.montserrat(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
}
