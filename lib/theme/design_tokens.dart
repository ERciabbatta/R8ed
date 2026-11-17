import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class R8edColors {
  // Brand Colors
  static const Color navy900 = Color(0xFF070F22);
  static const Color navy800 = Color(0xFF0B1A3A); // Primary Dark / Header
  static const Color navy700 = Color(0xFF16284F);

  static const Color gold500 = Color(0xFFE6B84E); // Brand Accent / Primary Action
  static const Color gold400 = Color(0xFFF3CD72);
  static const Color gold100 = Color(0xFFFBEFD0);

  // Surface & Neutral Colors
  static const Color surfaceBg = Color(0xFFF4F5F8); // Main Page Background
  static const Color surfaceCard = Color(0xFFFFFFFF); // Card & Sheet Background
  static const Color surfaceMuted = Color(0xFFEAEEF7); // Icon / Muted Container
  static const Color line = Color(0xFFE3E6EE); // Dividers & Borders

  // Text Colors
  static const Color textPrimary = Color(0xFF0B1A3A);
  static const Color textSecondary = Color(0xFF7A8499);
  static const Color textMuted = Color(0xFFB4BED3);
  static const Color textWhite = Colors.white;

  // Semantic Colors
  static const Color success = Color(0xFF2E9E6B);
  static const Color successBg = Color(0xFFDDF3E6);

  static const Color warning = Color(0xFFB7791F);
  static const Color warningBg = Color(0xFFFBEBC8);

  static const Color danger = Color(0xFFD64545);
  static const Color dangerBg = Color(0xFFFBE0E0);

  static const Color info = Color(0xFF2F5FB3);
  static const Color infoBg = Color(0xFFDDE8FA);
}

class R8edSpacing {
  static const double xs = 4.0;
  static const double s = 8.0;
  static const double m = 12.0;
  static const double l = 16.0;
  static const double xl = 20.0;
  static const double xxl = 24.0;
  static const double xxxl = 32.0;
}

class R8edRadii {
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double xxl = 24.0;
  static const double header = 28.0;
  static const double pill = 999.0;

  static final BorderRadius borderRadiusSm = BorderRadius.circular(sm);
  static final BorderRadius borderRadiusMd = BorderRadius.circular(md);
  static final BorderRadius borderRadiusLg = BorderRadius.circular(lg);
  static final BorderRadius borderRadiusXl = BorderRadius.circular(xl);
  static final BorderRadius borderRadiusXxl = BorderRadius.circular(xxl);
  static final BorderRadius borderRadiusPill = BorderRadius.circular(pill);
}

class R8edShadows {
  static const List<BoxShadow> card = [
    BoxShadow(
      color: Color(0x0F0B1A3A),
      blurRadius: 20,
      offset: Offset(0, 6),
    ),
  ];

  static const List<BoxShadow> floating = [
    BoxShadow(
      color: Color(0x1A070F22),
      blurRadius: 30,
      offset: Offset(0, 10),
    ),
  ];

  static const List<BoxShadow> goldGlow = [
    BoxShadow(
      color: Color(0x4DE6B84E),
      blurRadius: 16,
      offset: Offset(0, 4),
    ),
  ];
}

class R8edTypography {
  static TextStyle display1({Color color = R8edColors.textPrimary}) =>
      GoogleFonts.montserrat(
        fontSize: 28,
        fontWeight: FontWeight.w800,
        height: 1.1,
        color: color,
      );

  static TextStyle heading1({Color color = R8edColors.textPrimary}) =>
      GoogleFonts.montserrat(
        fontSize: 22,
        fontWeight: FontWeight.w800,
        height: 1.2,
        color: color,
      );

  static TextStyle heading2({Color color = R8edColors.textPrimary}) =>
      GoogleFonts.montserrat(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        height: 1.3,
        color: color,
      );

  static TextStyle heading3({Color color = R8edColors.textPrimary}) =>
      GoogleFonts.montserrat(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        height: 1.35,
        color: color,
      );

  static TextStyle body1({Color color = R8edColors.textPrimary}) =>
      GoogleFonts.montserrat(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        height: 1.45,
        color: color,
      );

  static TextStyle body2({Color color = R8edColors.textSecondary}) =>
      GoogleFonts.montserrat(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.4,
        color: color,
      );

  static TextStyle caption({Color color = R8edColors.textSecondary}) =>
      GoogleFonts.montserrat(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: color,
      );

  static TextStyle micro({Color color = R8edColors.textMuted}) =>
      GoogleFonts.montserrat(
        fontSize: 10,
        fontWeight: FontWeight.w700,
        height: 1.2,
        color: color,
      );
}