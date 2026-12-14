import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Premium Gen-Z neo-modern palette — lime accent on soft light / deep slate dark.
class AppColors {
  static Brightness _brightness = Brightness.light;

  static Brightness get brightness => _brightness;
  static bool get isDark => _brightness == Brightness.dark;

  /// Call when [ThemeMode] changes so adaptive getters stay in sync.
  static void bind(Brightness brightness) {
    _brightness = brightness;
  }

  // ── Brand (stable across themes) ──────────────────────────────────────────
  static const Color lime = Color(0xFFC8FF00);
  static const Color limeDeep = Color(0xFFB8F000);
  /// Always deep slate — buttons, selected pills, text/icons on lime.
  static const Color charcoal = Color(0xFF0F172A);
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color womenOnly = Color(0xFFEC4899);
  static const Color verified = Color(0xFF3B82F6);

  // ── Light tokens ──────────────────────────────────────────────────────────
  static const Color _lightBackground = Color(0xFFF4F5F9);
  static const Color _lightBackgroundWarm = Color(0xFFF9FAFC);
  static const Color _lightCard = Color(0xFFFFFFFF);
  static const Color _lightInk = Color(0xFF1E293B);
  static const Color _lightMuted = Color(0xFF64748B);
  static const Color _lightMutedSoft = Color(0xFF94A3B8);
  static const Color _lightSoftGray = Color(0xFFE2E8F0);
  static const Color _lightHairline = Color(0xFFF1F5F9);
  static const Color _lightGlass = Color(0xE6FFFFFF);

  // ── Dark tokens ───────────────────────────────────────────────────────────
  static const Color _darkBackground = Color(0xFF0B1120);
  static const Color _darkBackgroundWarm = Color(0xFF0F172A);
  static const Color _darkCard = Color(0xFF1E293B);
  static const Color _darkInk = Color(0xFFF8FAFC);
  static const Color _darkMuted = Color(0xFF94A3B8);
  static const Color _darkMutedSoft = Color(0xFF64748B);
  static const Color _darkSoftGray = Color(0xFF334155);
  static const Color _darkHairline = Color(0xFF334155);
  static const Color _darkGlass = Color(0xE61E293B);

  // ── Adaptive surfaces / text ──────────────────────────────────────────────
  static Color get background =>
      isDark ? _darkBackground : _lightBackground;
  static Color get backgroundWarm =>
      isDark ? _darkBackgroundWarm : _lightBackgroundWarm;
  static Color get card => isDark ? _darkCard : _lightCard;
  static Color get ink => isDark ? _darkInk : _lightInk;
  static Color get muted => isDark ? _darkMuted : _lightMuted;
  static Color get mutedSoft => isDark ? _darkMutedSoft : _lightMutedSoft;
  static Color get softGray => isDark ? _darkSoftGray : _lightSoftGray;
  static Color get hairline => isDark ? _darkHairline : _lightHairline;
  static Color get glass => isDark ? _darkGlass : _lightGlass;

  /// Primary readable text on scaffold/cards (white in dark, charcoal in light).
  static Color get text => isDark ? _darkInk : charcoal;

  /// Subtle card border in dark mode; hairline in light.
  static Color get border => isDark ? _darkSoftGray : _lightHairline;

  /// Scaffold gradient end stop.
  static Color get scaffoldGlow =>
      isDark ? const Color(0xFF111827) : const Color(0xFFEEF0F6);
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

  /// Shared splash — identical on light/dark avoids `_InkFeatures` GlobalKey
  /// collisions when [themeMode] flips mid-ripple.
  static const InteractiveInkFeatureFactory _splash = NoSplash.splashFactory;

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

  static ThemeData get light => _build(Brightness.light);

  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scaffold =
        dark ? AppColors._darkBackground : AppColors._lightBackground;
    final card = dark ? AppColors._darkCard : AppColors._lightCard;
    final ink = dark ? AppColors._darkInk : AppColors.charcoal;
    final body = dark ? AppColors._darkInk : AppColors._lightInk;
    final muted = dark ? AppColors._darkMuted : AppColors._lightMuted;
    final mutedSoft =
        dark ? AppColors._darkMutedSoft : AppColors._lightMutedSoft;
    final hairline =
        dark ? AppColors._darkHairline : AppColors._lightHairline;
    final softGray =
        dark ? AppColors._darkSoftGray : AppColors._lightSoftGray;
    final family = _fontFamily;

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      splashFactory: _splash,
      highlightColor: Colors.transparent,
      splashColor: AppColors.lime.withValues(alpha: 0.12),
      scaffoldBackgroundColor: scaffold,
      canvasColor: scaffold,
      cardColor: card,
      dividerColor: hairline,
      fontFamily: family,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: dark ? AppColors.lime : AppColors.charcoal,
        onPrimary: dark ? AppColors.charcoal : AppColors.lime,
        secondary: AppColors.lime,
        onSecondary: AppColors.charcoal,
        error: const Color(0xFFDC2626),
        onError: Colors.white,
        surface: card,
        onSurface: ink,
      ),
    );

    final textTheme = base.textTheme
        .apply(
          fontFamily: family,
          bodyColor: body,
          displayColor: ink,
        )
        .copyWith(
          displaySmall: jakarta(
            fontSize: 34,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.2,
            height: 1.1,
            color: ink,
          ),
          headlineLarge: jakarta(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.8,
            height: 1.15,
            color: ink,
          ),
          headlineSmall: jakarta(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.6,
            height: 1.2,
            color: ink,
          ),
          titleLarge: jakarta(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: ink,
          ),
          titleMedium: jakarta(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
            color: ink,
          ),
          titleSmall: jakarta(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: body,
          ),
          bodyLarge: jakarta(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            height: 1.45,
            color: body,
          ),
          bodyMedium: jakarta(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            height: 1.45,
            color: body,
          ),
          bodySmall: jakarta(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            height: 1.4,
            color: muted,
          ),
          labelLarge: jakarta(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: ink,
          ),
          labelMedium: jakarta(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
            color: body,
          ),
          labelSmall: jakarta(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
            color: muted,
          ),
        );

    return base.copyWith(
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      listTileTheme: ListTileThemeData(
        iconColor: muted,
        textColor: ink,
        subtitleTextStyle: jakarta(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: muted,
        ),
        titleTextStyle: jakarta(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: ink,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.charcoal;
          }
          return softGray;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.lime;
          }
          return softGray.withValues(alpha: 0.5);
        }),
      ),
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: scaffold,
        foregroundColor: ink,
        centerTitle: false,
        titleTextStyle: jakarta(
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
          color: ink,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: hairline,
        selectedColor: AppColors.lime,
        labelStyle: jakarta(
          fontWeight: FontWeight.w600,
          fontSize: 13,
          color: ink,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.pill),
        ),
        side: BorderSide.none,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: dark ? AppColors.lime : AppColors.charcoal,
          foregroundColor: dark ? AppColors.charcoal : AppColors.lime,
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
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          side: BorderSide(color: softGray),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: dark ? AppColors.lime : AppColors.verified,
          textStyle: jakarta(fontWeight: FontWeight.w700, fontSize: 14),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? AppColors._darkBackgroundWarm : card,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.lg),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.lg),
          borderSide: BorderSide(
            color: dark ? softGray : Colors.transparent,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.lg),
          borderSide: const BorderSide(color: AppColors.lime, width: 1.5),
        ),
        hintStyle: jakarta(
          color: mutedSoft,
          fontWeight: FontWeight.w500,
        ),
        labelStyle: jakarta(
          color: muted,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        shadowColor: AppColors.charcoal.withValues(alpha: dark ? 0.35 : 0.08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.xl),
          side: dark ? BorderSide(color: softGray) : BorderSide.none,
        ),
        margin: EdgeInsets.zero,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: card,
        modalBackgroundColor: card,
        surfaceTintColor: Colors.transparent,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: jakarta(
          fontSize: 18,
          fontWeight: FontWeight.w900,
          color: ink,
        ),
        contentTextStyle: jakarta(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: muted,
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: ink,
        unselectedLabelColor: muted,
        indicatorColor: AppColors.lime,
        dividerColor: Colors.transparent,
      ),
      dividerTheme: DividerThemeData(
        color: hairline,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: dark ? AppColors._darkCard : AppColors.charcoal,
        contentTextStyle: jakarta(
          color: AppColors.lime,
          fontWeight: FontWeight.w700,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      iconTheme: IconThemeData(color: ink),
    );
  }
}

class AppShadows {
  static List<BoxShadow> get soft => AppColors.isDark
      ? const []
      : [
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

  static List<BoxShadow> get card => AppColors.isDark
      ? const []
      : [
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

  static List<BoxShadow> get lift => AppColors.isDark
      ? [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ]
      : [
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
