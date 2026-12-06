import 'package:flutter/material.dart';

/// Semantic color accents tailored to Sky: Children of the Light.
class SkyColors {
  SkyColors._();

  // Starlight Dark palette
  static const darkCanvas = Color(0xFF0B1020);
  static const darkSurface = Color(0xFF141C33);
  static const darkSurfaceElevated = Color(0xFF1C2644);
  static const darkBorder = Color(0xFF28355A);

  // Daylight palette
  static const lightCanvas = Color(0xFFF6F4EE);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightSurfaceElevated = Color(0xFFEEE9DC);
  static const lightBorder = Color(0xFFE2DCCD);

  // Signature Sky accents
  static const candleGold = Color(0xFFF5C26B);
  static const candleGoldDeep = Color(0xFFC57E18);
  static const skyCyan = Color(0xFF72C9E8);
  static const shardRed = Color(0xFFF0647A);
  static const shardBlack = Color(0xFF8B98B8);
  static const meadowGreen = Color(0xFF6DD3A0);
}

/// Builds the custom Starlight Dark and Daylight themes for SkyLight.
class SkyLightTheme {
  SkyLightTheme._();

  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: SkyColors.candleGold,
      onPrimary: Color(0xFF241600),
      secondary: SkyColors.skyCyan,
      onSecondary: Color(0xFF00202C),
      tertiary: SkyColors.meadowGreen,
      error: SkyColors.shardRed,
      surface: SkyColors.darkSurface,
      onSurface: Color(0xFFF1F4FC),
      onSurfaceVariant: Color(0xFF9EA9C7),
      outlineVariant: SkyColors.darkBorder,
    );

    return _buildTheme(
      scheme: scheme,
      scaffoldBg: SkyColors.darkCanvas,
      cardBg: SkyColors.darkSurface,
      borderColor: SkyColors.darkBorder,
      navBg: const Color(0xFF0F162B),
    );
  }

  static ThemeData light() {
    const scheme = ColorScheme.light(
      primary: SkyColors.candleGoldDeep,
      onPrimary: Colors.white,
      secondary: Color(0xFF1F7FA3),
      onSecondary: Colors.white,
      tertiary: Color(0xFF248556),
      error: Color(0xFFC73851),
      surface: SkyColors.lightSurface,
      onSurface: Color(0xFF1B2338),
      onSurfaceVariant: Color(0xFF5A647E),
      outlineVariant: SkyColors.lightBorder,
    );

    return _buildTheme(
      scheme: scheme,
      scaffoldBg: SkyColors.lightCanvas,
      cardBg: SkyColors.lightSurface,
      borderColor: SkyColors.lightBorder,
      navBg: SkyColors.lightSurface,
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme scheme,
    required Color scaffoldBg,
    required Color cardBg,
    required Color borderColor,
    required Color navBg,
  }) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffoldBg,
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBg,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: scheme.onSurface,
          fontSize: 22,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardBg,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: borderColor),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: navBg,
        indicatorColor: scheme.primary.withValues(alpha: 0.18),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          );
        }),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        side: BorderSide(color: borderColor),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: borderColor),
        ),
      ),
    );
  }
}
