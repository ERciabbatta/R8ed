import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

abstract final class R8Colors {
  static const navy = Color(0xFF0B1A3A);
  static const gold = Color(0xFFFFB800);
  static const goldSoft = Color(0xFFFBE7A8);
  static const background = Color(0xFFEFF2F9);
  static const surface = Colors.white;
  static const textMuted = Color(0xFF6B7385);
  static const border = Color(0xFFD5D9E4);
  static const error = Color(0xFFD64545);
  static const success = Color(0xFF23845B);
}

ThemeData buildR8Theme() {
  final scheme = ColorScheme.light(
    primary: R8Colors.navy,
    onPrimary: Colors.white,
    secondary: R8Colors.gold,
    onSecondary: R8Colors.navy,
    error: R8Colors.error,
    onError: Colors.white,
    surface: R8Colors.surface,
    onSurface: R8Colors.navy,
    surfaceContainerHighest: R8Colors.background,
    outline: R8Colors.border,
  );
  final montserrat = GoogleFonts.montserratTextTheme().apply(
    bodyColor: R8Colors.navy,
    displayColor: R8Colors.navy,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: R8Colors.background,
    textTheme: montserrat,
    primaryTextTheme: GoogleFonts.montserratTextTheme().apply(
      bodyColor: Colors.white,
      displayColor: Colors.white,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: R8Colors.navy,
      foregroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: GoogleFonts.montserrat(
        color: Colors.white,
        fontSize: 18,
        fontWeight: FontWeight.w800,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      hintStyle: GoogleFonts.montserrat(
        color: R8Colors.textMuted,
        fontSize: 14,
      ),
      errorStyle: GoogleFonts.montserrat(color: R8Colors.error, fontSize: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: R8Colors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: R8Colors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: R8Colors.navy, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: R8Colors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: R8Colors.error, width: 1.5),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: R8Colors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titleTextStyle: GoogleFonts.montserrat(
        color: R8Colors.navy,
        fontSize: 17,
        fontWeight: FontWeight.w800,
      ),
      contentTextStyle: GoogleFonts.montserrat(
        color: R8Colors.textMuted,
        fontSize: 14,
        height: 1.4,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: R8Colors.navy,
      contentTextStyle: GoogleFonts.montserrat(
        color: Colors.white,
        fontSize: 13,
        fontWeight: FontWeight.w500,
      ),
      actionTextColor: R8Colors.gold,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: R8Colors.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: R8Colors.border,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: R8Colors.surface,
      surfaceTintColor: Colors.transparent,
      headerBackgroundColor: R8Colors.navy,
      headerForegroundColor: Colors.white,
      todayForegroundColor: const WidgetStatePropertyAll(R8Colors.navy),
      todayBorder: const BorderSide(color: R8Colors.gold, width: 2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: R8Colors.surface,
      dialBackgroundColor: R8Colors.background,
      dialHandColor: R8Colors.navy,
      hourMinuteColor: R8Colors.background,
      hourMinuteTextColor: R8Colors.navy,
      dayPeriodColor: R8Colors.goldSoft,
      dayPeriodTextColor: R8Colors.navy,
      entryModeIconColor: R8Colors.navy,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: R8Colors.surface,
      surfaceTintColor: Colors.transparent,
      textStyle: GoogleFonts.montserrat(color: R8Colors.navy, fontSize: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: R8Colors.navy,
      textColor: R8Colors.navy,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      minVerticalPadding: 10,
      minLeadingWidth: 40,
      titleTextStyle: GoogleFonts.montserrat(
        color: R8Colors.navy,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      subtitleTextStyle: GoogleFonts.montserrat(
        color: R8Colors.textMuted,
        fontSize: 12,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: R8Colors.navy,
        textStyle: GoogleFonts.montserrat(fontWeight: FontWeight.w700),
        minimumSize: const Size(48, 48),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: R8Colors.navy,
        foregroundColor: Colors.white,
        textStyle: GoogleFonts.montserrat(fontWeight: FontWeight.w700),
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: R8Colors.navy,
        textStyle: GoogleFonts.montserrat(fontWeight: FontWeight.w700),
        minimumSize: const Size(48, 48),
        side: const BorderSide(color: R8Colors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: R8Colors.surface,
      selectedColor: R8Colors.gold,
      secondarySelectedColor: R8Colors.gold,
      checkmarkColor: R8Colors.navy,
      side: const BorderSide(color: R8Colors.border),
      labelStyle: GoogleFonts.montserrat(
        color: R8Colors.navy,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    dividerTheme: const DividerThemeData(color: R8Colors.border, thickness: 1),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: R8Colors.gold,
      linearTrackColor: R8Colors.goldSoft,
    ),
  );
}
