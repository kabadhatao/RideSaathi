import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Premium Gen-Z neo-modern palette — lime accent on soft light canvas.
class AppColors {
  static const Color background = Color(0xFFF4F5F9);
  static const Color backgroundWarm = Color(0xFFF9FAFC);
  static const Color lime = Color(0xFFC8FF00);
  static const Color limeDeep = Color(0xFFB8F000);
  static const Color charcoal = Color(0xFF0F172A);
  static const Color ink = Color(0xFF1E293B);
  static const Color card = Color(0xFFFFFFFF);
  static const Color muted = Color(0xFF64748B);
  static const Color mutedSoft = Color(0xFF94A3B8);
  static const Color softGray = Color(0xFFE2E8F0);
  static const Color hairline = Color(0xFFF1F5F9);
  static const Color glass = Color(0xE6FFFFFF);
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color womenOnly = Color(0xFFEC4899);
  static const Color verified = Color(0xFF3B82F6);
}

class AppRadii {
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 28;
  static const double pill = 999;
}

class AppSpacing {
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 28;
  static const double xxl = 36;
}

class AppTheme {
  static String? get _fontFamily => GoogleFonts.plusJakartaSans().fontFamily;

  static TextStyle jakarta({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? letterSpacing,
    double? height,
  }) {
    return GoogleFonts.plusJakartaSans(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
    );
  }

  static ThemeData get light {
    final family = _fontFamily;
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.background,
      fontFamily: family,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.lime,
        brightness: Brightness.light,
        primary: AppColors.charcoal,
        secondary: AppColors.lime,
        surface: AppColors.card,
        onPrimary: AppColors.lime,
        onSecondary: AppColors.charcoal,
      ),
    );

    final textTheme = base.textTheme
        .apply(
          fontFamily: family,
          bodyColor: AppColors.ink,
          displayColor: AppColors.charcoal,
        )
        .copyWith(
          displaySmall: jakarta(
            fontSize: 34,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.2,
            height: 1.1,
            color: AppColors.charcoal,
          ),
          headlineLarge: jakarta(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.8,
            height: 1.15,
            color: AppColors.charcoal,
          ),
          headlineSmall: jakarta(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.6,
            height: 1.2,
            color: AppColors.charcoal,
          ),
          titleLarge: jakarta(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: AppColors.charcoal,
          ),
          titleMedium: jakarta(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
            color: AppColors.charcoal,
          ),
          titleSmall: jakarta(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
          bodyLarge: jakarta(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            height: 1.45,
            color: AppColors.ink,
          ),
          bodyMedium: jakarta(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            height: 1.45,
            color: AppColors.ink,
          ),
          bodySmall: jakarta(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            height: 1.4,
            color: AppColors.muted,
          ),
          labelLarge: jakarta(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.charcoal,
          ),
          labelMedium: jakarta(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
            color: AppColors.ink,
          ),
          labelSmall: jakarta(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
            color: AppColors.muted,
          ),
        );

    return base.copyWith(
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.charcoal,
        centerTitle: false,
        titleTextStyle: jakarta(
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
          color: AppColors.charcoal,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.hairline,
        selectedColor: AppColors.lime,
        labelStyle: jakarta(
          fontWeight: FontWeight.w600,
          fontSize: 13,
          color: AppColors.charcoal,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.pill),
        ),
        side: BorderSide.none,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.charcoal,
          foregroundColor: AppColors.lime,
          elevation: 0,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.lg),
          ),
          textStyle: jakarta(
            fontWeight: FontWeight.w700,
            fontSize: 15,
            letterSpacing: -0.1,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.verified,
          textStyle: jakarta(fontWeight: FontWeight.w700, fontSize: 14),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.card,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.lg),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.lg),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.lg),
          borderSide: const BorderSide(color: AppColors.lime, width: 1.5),
        ),
        hintStyle: jakarta(
          color: AppColors.mutedSoft,
          fontWeight: FontWeight.w500,
        ),
        labelStyle: jakarta(
          color: AppColors.muted,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.card,
        elevation: 0,
        shadowColor: AppColors.charcoal.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.xl),
        ),
        margin: EdgeInsets.zero,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.hairline,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.charcoal,
        contentTextStyle: jakarta(
          color: AppColors.lime,
          fontWeight: FontWeight.w700,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

class AppShadows {
  static List<BoxShadow> soft = [
    BoxShadow(
      color: const Color(0xFF0F172A).withValues(alpha: 0.04),
      blurRadius: 16,
      offset: const Offset(0, 6),
    ),
    BoxShadow(
      color: const Color(0xFF0F172A).withValues(alpha: 0.03),
      blurRadius: 4,
      offset: const Offset(0, 1),
    ),
  ];

  static List<BoxShadow> card = [
    BoxShadow(
      color: const Color(0xFF0F172A).withValues(alpha: 0.05),
      blurRadius: 24,
      offset: const Offset(0, 10),
      spreadRadius: -4,
    ),
    BoxShadow(
      color: const Color(0xFF0F172A).withValues(alpha: 0.03),
      blurRadius: 8,
      offset: const Offset(0, 2),
    ),
  ];

  static List<BoxShadow> lift = [
    BoxShadow(
      color: const Color(0xFF0F172A).withValues(alpha: 0.10),
      blurRadius: 40,
      offset: const Offset(0, 18),
      spreadRadius: -8,
    ),
    BoxShadow(
      color: const Color(0xFF0F172A).withValues(alpha: 0.04),
      blurRadius: 12,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> limeGlow = [
    BoxShadow(
      color: AppColors.lime.withValues(alpha: 0.40),
      blurRadius: 24,
      offset: const Offset(0, 10),
      spreadRadius: -4,
    ),
  ];
}
