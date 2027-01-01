import 'package:flutter/material.dart';

@immutable
class CaloriaColors extends ThemeExtension<CaloriaColors> {
  const CaloriaColors({
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.pickerHighlight,
    required this.inkPrimary,
    required this.inkSecondary,
    required this.borderSubtle,
    required this.ctaBackground,
    required this.ctaForeground,
    required this.proteinColor,
    required this.carbsColor,
    required this.fatColor,
    required this.successColor,
    required this.warningColor,
    required this.dangerColor,
  });

  final Color background;
  final Color surface;
  final Color surfaceMuted;
  final Color pickerHighlight;
  final Color inkPrimary;
  final Color inkSecondary;
  final Color borderSubtle;
  final Color ctaBackground;
  final Color ctaForeground;
  final Color proteinColor;
  final Color carbsColor;
  final Color fatColor;
  final Color successColor;
  final Color warningColor;
  final Color dangerColor;

  static const light = CaloriaColors(
    background: Color(0xFFF7F8FA),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFEFEFF3),
    pickerHighlight: Color(0xFFE8E8EE),
    inkPrimary: Color(0xFF111318),
    inkSecondary: Color(0xFF6B7280),
    borderSubtle: Color(0xFFE6E8EE),
    ctaBackground: Color(0xFF111318),
    ctaForeground: Color(0xFFFFFFFF),
    proteinColor: Color(0xFFE11D48),
    carbsColor: Color(0xFFD97706),
    fatColor: Color(0xFF2563EB),
    successColor: Color(0xFF10B981),
    warningColor: Color(0xFFF59E0B),
    dangerColor: Color(0xFFEF4444),
  );

  static const dark = CaloriaColors(
    background: Color(0xFF0B0D12),
    surface: Color(0xFF151821),
    surfaceMuted: Color(0xFF202431),
    pickerHighlight: Color(0xFF252A38),
    inkPrimary: Color(0xFFF4F6FB),
    inkSecondary: Color(0xFF9CA3AF),
    borderSubtle: Color(0xFF262B38),
    ctaBackground: Color(0xFFF4F6FB),
    ctaForeground: Color(0xFF111318),
    proteinColor: Color(0xFFFB7185),
    carbsColor: Color(0xFFFBBF24),
    fatColor: Color(0xFF60A5FA),
    successColor: Color(0xFF34D399),
    warningColor: Color(0xFFFBBF24),
    dangerColor: Color(0xFFF87171),
  );

  @override
  CaloriaColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceMuted,
    Color? pickerHighlight,
    Color? inkPrimary,
    Color? inkSecondary,
    Color? borderSubtle,
    Color? ctaBackground,
    Color? ctaForeground,
    Color? proteinColor,
    Color? carbsColor,
    Color? fatColor,
    Color? successColor,
    Color? warningColor,
    Color? dangerColor,
  }) {
    return CaloriaColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      pickerHighlight: pickerHighlight ?? this.pickerHighlight,
      inkPrimary: inkPrimary ?? this.inkPrimary,
      inkSecondary: inkSecondary ?? this.inkSecondary,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      ctaBackground: ctaBackground ?? this.ctaBackground,
      ctaForeground: ctaForeground ?? this.ctaForeground,
      proteinColor: proteinColor ?? this.proteinColor,
      carbsColor: carbsColor ?? this.carbsColor,
      fatColor: fatColor ?? this.fatColor,
      successColor: successColor ?? this.successColor,
      warningColor: warningColor ?? this.warningColor,
      dangerColor: dangerColor ?? this.dangerColor,
    );
  }

  @override
  CaloriaColors lerp(ThemeExtension<CaloriaColors>? other, double t) {
    if (other is! CaloriaColors) return this;
    return CaloriaColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      pickerHighlight: Color.lerp(pickerHighlight, other.pickerHighlight, t)!,
      inkPrimary: Color.lerp(inkPrimary, other.inkPrimary, t)!,
      inkSecondary: Color.lerp(inkSecondary, other.inkSecondary, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      ctaBackground: Color.lerp(ctaBackground, other.ctaBackground, t)!,
      ctaForeground: Color.lerp(ctaForeground, other.ctaForeground, t)!,
      proteinColor: Color.lerp(proteinColor, other.proteinColor, t)!,
      carbsColor: Color.lerp(carbsColor, other.carbsColor, t)!,
      fatColor: Color.lerp(fatColor, other.fatColor, t)!,
      successColor: Color.lerp(successColor, other.successColor, t)!,
      warningColor: Color.lerp(warningColor, other.warningColor, t)!,
      dangerColor: Color.lerp(dangerColor, other.dangerColor, t)!,
    );
  }
}

extension CaloriaThemeContext on BuildContext {
  CaloriaColors get colors =>
      Theme.of(this).extension<CaloriaColors>() ?? CaloriaColors.light;
}

/// Paleta y temas Material 3 (Claro y Oscuro) inspirados en Cal AI / Fitia.
class AppTheme {
  AppTheme._();

  static const Color background = Color(0xFFF7F8FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFEFEFF3);
  static const Color inkPrimary = Color(0xFF111318);
  static const Color inkSecondary = Color(0xFF6B7280);
  static const Color borderSubtle = Color(0xFFE6E8EE);

  static const Color proteinColor = Color(0xFFE11D48);
  static const Color carbsColor = Color(0xFFD97706);
  static const Color fatColor = Color(0xFF2563EB);
  static const Color successColor = Color(0xFF10B981);
  static const Color warningColor = Color(0xFFF59E0B);
  static const Color dangerColor = Color(0xFFEF4444);

  static ThemeData lightTheme() => _buildTheme(Brightness.light);

  static ThemeData darkTheme() => _buildTheme(Brightness.dark);

  static ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final palette = isDark ? CaloriaColors.dark : CaloriaColors.light;

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: palette.ctaBackground,
      onPrimary: palette.ctaForeground,
      secondary: palette.successColor,
      onSecondary: palette.ctaForeground,
      error: palette.dangerColor,
      onError: Colors.white,
      surface: palette.surface,
      onSurface: palette.inkPrimary,
      outline: palette.borderSubtle,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: palette.background,
      extensions: [palette],
      appBarTheme: AppBarTheme(
        backgroundColor: palette.background,
        foregroundColor: palette.inkPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: palette.inkPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
        ),
      ),
      cardTheme: CardThemeData(
        color: palette.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: palette.borderSubtle),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: palette.borderSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: palette.borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: palette.inkPrimary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: palette.dangerColor),
        ),
        labelStyle: TextStyle(color: palette.inkSecondary, fontSize: 14),
        hintStyle: TextStyle(color: palette.inkSecondary, fontSize: 14),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: palette.ctaBackground,
          foregroundColor: palette.ctaForeground,
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          textStyle: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: palette.inkPrimary,
          minimumSize: const Size.fromHeight(48),
          side: BorderSide(color: palette.borderSubtle),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: palette.ctaBackground,
        foregroundColor: palette.ctaForeground,
        elevation: 3,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? palette.surfaceMuted : palette.inkPrimary,
        contentTextStyle: TextStyle(
          color: isDark ? palette.inkPrimary : Colors.white,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
    );
  }
}
