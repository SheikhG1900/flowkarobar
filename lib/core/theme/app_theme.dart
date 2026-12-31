import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flowkarobar/core/theme/app_colors.dart';

/// FlowKarobar Theme System
/// Modern Material Design 3 with Wortek-inspired gradients
class AppTheme {
  // Get text theme based on locale and selected font
  static TextTheme getTextTheme(String languageCode, String fontName,
      {double letterSpacing = 0.0, double lineSpacing = 1.2}) {
    // Helper to get GoogleFont method by name dynamically with robust hardcoded fallbacks
    TextStyle getFont(TextStyle baseStyle) {
      try {
        return GoogleFonts.getFont(fontName,
            textStyle: baseStyle.copyWith(
                letterSpacing: letterSpacing, height: lineSpacing));
      } catch (_) {
        if (languageCode == 'hi') {
          return GoogleFonts.notoSansDevanagari(
              textStyle: baseStyle.copyWith(
                  letterSpacing: letterSpacing, height: lineSpacing));
        } else if (languageCode == 'ur') {
          return GoogleFonts.marhey(
              textStyle: baseStyle.copyWith(
                  letterSpacing: letterSpacing, height: lineSpacing));
        } else {
          return GoogleFonts.inter(
              textStyle: baseStyle.copyWith(
                  letterSpacing: letterSpacing, height: lineSpacing));
        }
      }
    }

    // Map the selected font to the appropriate TextTheme dynamically with robust fallbacks
    TextTheme baseTextTheme;
    try {
      baseTextTheme = GoogleFonts.getTextTheme(fontName);
    } catch (_) {
      if (languageCode == 'hi') {
        baseTextTheme = GoogleFonts.notoSansDevanagariTextTheme();
      } else if (languageCode == 'ur') {
        baseTextTheme = GoogleFonts.marheyTextTheme();
      } else {
        baseTextTheme = GoogleFonts.interTextTheme();
      }
    }

    // Apply custom sizes/weights
    return baseTextTheme.copyWith(
      displayLarge:
          getFont(const TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
      displayMedium:
          getFont(const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
      displaySmall:
          getFont(const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
      headlineLarge:
          getFont(const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
      headlineMedium:
          getFont(const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
      headlineSmall:
          getFont(const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
      titleLarge:
          getFont(const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
      titleMedium:
          getFont(const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
      titleSmall:
          getFont(const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
      bodyLarge:
          getFont(const TextStyle(fontSize: 16, fontWeight: FontWeight.w400)),
      bodyMedium:
          getFont(const TextStyle(fontSize: 14, fontWeight: FontWeight.w400)),
      bodySmall:
          getFont(const TextStyle(fontSize: 12, fontWeight: FontWeight.w400)),
      labelLarge:
          getFont(const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
      labelMedium:
          getFont(const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
      labelSmall:
          getFont(const TextStyle(fontSize: 10, fontWeight: FontWeight.w600)),
    );
  }

  // Helper for consistent text shadows
  static List<Shadow> textShadow({double blurMultiplier = 1.0, Color? color}) {
    return [
      Shadow(
        color: (color ?? const Color.fromARGB(255, 135, 0, 123))
            .withValues(alpha: 0.4 / 1.0),
        offset: Offset(0, 1 * blurMultiplier),
        blurRadius: 1 * blurMultiplier,
      ),
    ];
  }

  /// Optional Appearance overrides for Material ColorScheme roles.
  /// Null fields keep the business-accent-derived defaults.
  static ColorScheme applySchemeOverrides(
    ColorScheme base, {
    Color? primary,
    Color? onPrimary,
    Color? primaryContainer,
    Color? onPrimaryContainer,
    Color? secondary,
    Color? onSecondary,
    Color? secondaryContainer,
    Color? onSecondaryContainer,
    Color? surface,
    Color? onSurface,
    Color? surfaceContainerHighest,
    Color? onSurfaceVariant,
    Color? outline,
    Color? outlineVariant,
  }) {
    return base.copyWith(
      primary: primary ?? base.primary,
      onPrimary: onPrimary ?? base.onPrimary,
      primaryContainer: primaryContainer ?? base.primaryContainer,
      onPrimaryContainer: onPrimaryContainer ?? base.onPrimaryContainer,
      secondary: secondary ?? base.secondary,
      onSecondary: onSecondary ?? base.onSecondary,
      secondaryContainer: secondaryContainer ?? base.secondaryContainer,
      onSecondaryContainer: onSecondaryContainer ?? base.onSecondaryContainer,
      surface: surface ?? base.surface,
      onSurface: onSurface ?? base.onSurface,
      surfaceContainerHighest:
          surfaceContainerHighest ?? base.surfaceContainerHighest,
      onSurfaceVariant: onSurfaceVariant ?? base.onSurfaceVariant,
      outline: outline ?? base.outline,
      outlineVariant: outlineVariant ?? base.outlineVariant,
    );
  }

  /// Business-accent-derived ColorScheme before Appearance Advanced overrides.
  /// Secondary/tertiary are derived from [primaryColor] — no hardcoded cyan/blue
  /// brand leftovers (those made TextFields stay blue under monochrome presets).
  static ColorScheme baseColorScheme({
    required Brightness brightness,
    required Color primaryColor,
  }) {
    final primary = primaryColor;
    if (brightness == Brightness.light) {
      final onPrimary =
          primary.computeLuminance() > 0.55 ? Colors.black87 : Colors.white;
      return ColorScheme.light(
        primary: primary,
        onPrimary: onPrimary,
        primaryContainer: primary.withValues(alpha: 0.14),
        onPrimaryContainer: Color.lerp(Colors.black, primary, 0.85) ?? primary,
        secondary: Color.lerp(primary, Colors.grey.shade700, 0.25) ?? primary,
        onSecondary: onPrimary,
        secondaryContainer: primary.withValues(alpha: 0.1),
        onSecondaryContainer:
            Color.lerp(Colors.black, primary, 0.75) ?? primary,
        tertiary: Color.lerp(primary, Colors.grey.shade600, 0.35) ?? primary,
        onTertiary: onPrimary,
        tertiaryContainer: primary.withValues(alpha: 0.08),
        onTertiaryContainer:
            Color.lerp(Colors.black, primary, 0.7) ?? primary,
        error: AppColors.error,
        onError: Colors.white,
        errorContainer: const Color(0xFFFFDAD6),
        onErrorContainer: const Color(0xFF93000A),
        surface: AppColors.lightCard,
        onSurface: AppColors.lightText,
        // Untinted — TextField fill; Appearance overrides via schemeSurfaceContainerHighest.
        surfaceContainerHighest: AppColors.lightSurface,
        onSurfaceVariant: AppColors.lightTextSecondary,
        outline: AppColors.lightBorder,
        outlineVariant: AppColors.lightDivider,
        shadow: const Color(0x1A000000),
        scrim: const Color(0x80000000),
        inverseSurface: AppColors.darkCard,
        onInverseSurface: AppColors.darkText,
        inversePrimary: primary,
      );
    }

    final onPrimary =
        primary.computeLuminance() > 0.55 ? Colors.black87 : Colors.white;
    return ColorScheme.dark(
      primary: primary,
      onPrimary: onPrimary,
      primaryContainer: Color.lerp(Colors.black, primary, 0.45) ?? primary,
      onPrimaryContainer: Color.lerp(Colors.white, primary, 0.2) ?? Colors.white,
      secondary: Color.lerp(primary, Colors.white, 0.2) ?? primary,
      onSecondary: onPrimary,
      secondaryContainer: Color.lerp(Colors.black, primary, 0.55) ?? primary,
      onSecondaryContainer:
          Color.lerp(Colors.white, primary, 0.25) ?? Colors.white,
      tertiary: Color.lerp(primary, Colors.white, 0.3) ?? primary,
      onTertiary: onPrimary,
      tertiaryContainer: Color.lerp(Colors.black, primary, 0.5) ?? primary,
      onTertiaryContainer:
          Color.lerp(Colors.white, primary, 0.2) ?? Colors.white,
      error: const Color(0xFFFF8A8A),
      onError: const Color(0xFF1A1F3A),
      errorContainer: const Color(0xFF93000A),
      onErrorContainer: const Color(0xFFFFDAD6),
      surface: AppColors.darkCard,
      onSurface: AppColors.darkText,
      // Untinted — TextField fill; Appearance overrides via schemeSurfaceContainerHighest.
      surfaceContainerHighest: AppColors.darkSurface,
      onSurfaceVariant: AppColors.darkTextSecondary,
      outline: AppColors.darkBorder,
      outlineVariant: AppColors.darkDivider,
      shadow: const Color(0x4D000000),
      scrim: const Color(0xB3000000),
      inverseSurface: AppColors.lightCard,
      onInverseSurface: Color.lerp(AppColors.lightText, primary, .1),
      inversePrimary: primary,
    );
  }

  /// M3 input theme: fill follows [colorScheme.surfaceContainerHighest]
  /// (Appearance Advanced); focused outline/cursor follow [colorScheme.primary].
  static InputDecorationThemeData _inputDecorationTheme(
    ColorScheme colorScheme, {
    required bool isDark,
  }) {
    final radius = BorderRadius.circular(12);
    final idleSide = BorderSide(
      color: colorScheme.outline.withValues(alpha: isDark ? 0.65 : 0.55),
    );
    final focusedSide = BorderSide(color: colorScheme.primary, width: 2);
    final stateBorder = WidgetStateBorderSide.resolveWith((states) {
      if (states.contains(WidgetState.error)) {
        return BorderSide(
          color: colorScheme.error,
          width: states.contains(WidgetState.focused) ? 2 : 1,
        );
      }
      if (states.contains(WidgetState.focused)) return focusedSide;
      return idleSide;
    });
    return InputDecorationThemeData(
      filled: true,
      fillColor: colorScheme.surfaceContainerHighest,
      outlineBorder: stateBorder,
      activeIndicatorBorder: stateBorder,
      border: OutlineInputBorder(borderRadius: radius, borderSide: idleSide),
      enabledBorder:
          OutlineInputBorder(borderRadius: radius, borderSide: idleSide),
      focusedBorder:
          OutlineInputBorder(borderRadius: radius, borderSide: focusedSide),
      errorBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: colorScheme.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: colorScheme.error, width: 2),
      ),
      floatingLabelStyle: TextStyle(color: colorScheme.primary),
      focusColor: colorScheme.primary,
      prefixIconColor: WidgetStateColor.resolveWith((states) {
        if (states.contains(WidgetState.focused)) return colorScheme.primary;
        return colorScheme.onSurfaceVariant;
      }),
      suffixIconColor: colorScheme.onSurfaceVariant,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    );
  }

  // Light Theme with Wortek colors
  static ThemeData lightTheme(String languageCode, String fontName,
      {Color? primaryColor,
      double letterSpacing = 0.0,
      double lineSpacing = 1.2,
      Color? schemePrimary,
      Color? schemeOnPrimary,
      Color? schemePrimaryContainer,
      Color? schemeOnPrimaryContainer,
      Color? schemeSecondary,
      Color? schemeOnSecondary,
      Color? schemeSecondaryContainer,
      Color? schemeOnSecondaryContainer,
      Color? schemeSurface,
      Color? schemeOnSurface,
      Color? schemeSurfaceContainerHighest,
      Color? schemeOnSurfaceVariant,
      Color? schemeOutline,
      Color? schemeOutlineVariant}) {
    final textTheme = getTextTheme(languageCode, fontName,
        letterSpacing: letterSpacing, lineSpacing: lineSpacing);
    final primary = primaryColor ?? const Color.fromARGB(255, 0, 82, 98);
    final colorScheme = applySchemeOverrides(
      baseColorScheme(brightness: Brightness.light, primaryColor: primary),
      primary: schemePrimary,
      onPrimary: schemeOnPrimary,
      primaryContainer: schemePrimaryContainer,
      onPrimaryContainer: schemeOnPrimaryContainer,
      secondary: schemeSecondary,
      onSecondary: schemeOnSecondary,
      secondaryContainer: schemeSecondaryContainer,
      onSecondaryContainer: schemeOnSecondaryContainer,
      surface: schemeSurface,
      onSurface: schemeOnSurface,
      surfaceContainerHighest: schemeSurfaceContainerHighest,
      onSurfaceVariant: schemeOnSurfaceVariant,
      outline: schemeOutline,
      outlineVariant: schemeOutlineVariant,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: textTheme.bodyMedium?.fontFamily,

      // Color Scheme (GermGuard-inspired Cyan/Blue)
      colorScheme: colorScheme,

      // Scaffold
      scaffoldBackgroundColor:
          Color.lerp(AppColors.lightBackground, primary, .07) ??
              AppColors.lightBackground,

      // AppBar (transparent for gradient backgrounds)
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        backgroundColor: Colors.transparent,
        // Trailing inset for action icons (dashboard opts out).
        actionsPadding: const EdgeInsetsDirectional.only(end: 8),
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarDividerColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark, // For Android (dark icons)
          statusBarBrightness: Brightness.light, // For iOS (dark icons)
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
        foregroundColor:
            Color.lerp(AppColors.lightText, primary, .1) ?? AppColors.lightText,
        titleTextStyle: textTheme.headlineSmall?.copyWith(
          color: Color.lerp(AppColors.lightText, primary, .1) ??
              AppColors.lightText,
          fontWeight: FontWeight.bold,
        ),
        iconTheme: IconThemeData(
          color: Color.lerp(AppColors.lightText, primary, .1) ??
              AppColors.lightText,
          size: 24,
        ),
      ),

      // Cards with diagonal beveled border (top-left + bottom-right)
      cardTheme: CardThemeData(
        elevation: 2,
        color: Color.lerp(AppColors.lightCard, primary, .05) ??
            AppColors.lightCard,
        shadowColor: Color.lerp(AppColors.lightBorder, primary, .1) ??
            AppColors.lightBorder,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            bottomRight: Radius.circular(20),
          ),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),

      // FAB with gradient colors
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: Color.lerp(Colors.white, primary, .1) ?? Colors.white,
        elevation: 4,
        highlightElevation: 8,
        shape: const CircleBorder(),
      ),

      // Bottom Navigation Bar
      navigationBarTheme: NavigationBarThemeData(
        elevation: 0,
        backgroundColor: Color.lerp(AppColors.lightCard, primary, .05) ??
            AppColors.lightCard,
        indicatorColor: primary.withValues(alpha: 0.1 / 1.0),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return textTheme.labelMedium?.copyWith(
              color: Color.lerp(AppColors.deepBlue, primary, .1) ??
                  AppColors.deepBlue,
              fontWeight: FontWeight.w600,
            );
          }
          return textTheme.labelMedium?.copyWith(
            color: Color.lerp(AppColors.lightTextSecondary, primary, .1) ??
                AppColors.lightTextSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(
                color: (Color.lerp(AppColors.deepBlue, primary, .1) ??
                    AppColors.deepBlue),
                size: 24);
          }
          return IconThemeData(
              color: Color.lerp(AppColors.lightTextSecondary, primary, .1) ??
                  AppColors.lightTextSecondary,
              size: 24);
        }),
      ),

      inputDecorationTheme: _inputDecorationTheme(colorScheme, isDark: false),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: colorScheme.primary,
        selectionColor: colorScheme.primary.withValues(alpha: 0.35),
        selectionHandleColor: colorScheme.primary,
      ),

      // Divider
      dividerTheme: DividerThemeData(
        color: Color.lerp(AppColors.lightDivider, primary, .1),
        thickness: 1,
        space: 1,
      ),

      // Chip
      chipTheme: ChipThemeData(
        backgroundColor: Color.lerp(AppColors.lightSurface, primary, .05) ??
            AppColors.lightSurface,
        selectedColor: primary.withValues(alpha: 0.15 / 1.0),
        labelStyle: textTheme.labelMedium,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),

      // Text Theme
      textTheme: textTheme.apply(
        bodyColor:
            Color.lerp(AppColors.lightText, primary, .1) ?? AppColors.lightText,
        displayColor:
            Color.lerp(AppColors.lightText, primary, .1) ?? AppColors.lightText,
      ),
    );
  }

  // Dark Theme with Wortek colors
  static ThemeData darkTheme(String languageCode, String fontName,
      {Color? primaryColor,
      double letterSpacing = 0.0,
      double lineSpacing = 1.2,
      Color? schemePrimary,
      Color? schemeOnPrimary,
      Color? schemePrimaryContainer,
      Color? schemeOnPrimaryContainer,
      Color? schemeSecondary,
      Color? schemeOnSecondary,
      Color? schemeSecondaryContainer,
      Color? schemeOnSecondaryContainer,
      Color? schemeSurface,
      Color? schemeOnSurface,
      Color? schemeSurfaceContainerHighest,
      Color? schemeOnSurfaceVariant,
      Color? schemeOutline,
      Color? schemeOutlineVariant}) {
    final textTheme = getTextTheme(languageCode, fontName,
        letterSpacing: letterSpacing, lineSpacing: lineSpacing);
    final primary = primaryColor ?? AppColors.brightCyan;
    final colorScheme = applySchemeOverrides(
      baseColorScheme(brightness: Brightness.dark, primaryColor: primary),
      primary: schemePrimary,
      onPrimary: schemeOnPrimary,
      primaryContainer: schemePrimaryContainer,
      onPrimaryContainer: schemeOnPrimaryContainer,
      secondary: schemeSecondary,
      onSecondary: schemeOnSecondary,
      secondaryContainer: schemeSecondaryContainer,
      onSecondaryContainer: schemeOnSecondaryContainer,
      surface: schemeSurface,
      onSurface: schemeOnSurface,
      surfaceContainerHighest: schemeSurfaceContainerHighest,
      onSurfaceVariant: schemeOnSurfaceVariant,
      outline: schemeOutline,
      outlineVariant: schemeOutlineVariant,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: textTheme.bodyMedium?.fontFamily,

      // Color Scheme (GermGuard Dark - Professional Cyan)
      colorScheme: colorScheme,

      // Scaffold
      scaffoldBackgroundColor:
          Color.lerp(AppColors.darkBackground, primary, .15),

      // AppBar
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        backgroundColor: Colors.transparent,
        // Trailing inset for action icons (dashboard opts out).
        actionsPadding: const EdgeInsetsDirectional.only(end: 8),
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarDividerColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light, // For Android (light icons)
          statusBarBrightness: Brightness.dark, // For iOS (light icons)
          systemNavigationBarIconBrightness: Brightness.light,
        ),
        foregroundColor: AppColors.darkText,
        titleTextStyle: textTheme.headlineSmall?.copyWith(
          color: AppColors.darkText,
          fontWeight: FontWeight.bold,
        ),
        iconTheme: IconThemeData(
          color: AppColors.darkText,
          size: 24,
        ),
      ),

      // Cards with diagonal beveled border (top-left + bottom-right)
      cardTheme: CardThemeData(
        elevation: 4,
        color:
            Color.lerp(AppColors.darkCard, primary, .1) ?? AppColors.darkCard,
        shadowColor: Colors.black.withValues(alpha: 0.3 / 1.0),
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            bottomRight: Radius.circular(20),
          ),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),

      // FAB
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: Color.lerp(const Color(0xFF003D57), primary, .1),
        elevation: 4,
        highlightElevation: 8,
        shape: const CircleBorder(),
      ),

      // Bottom Navigation Bar
      navigationBarTheme: NavigationBarThemeData(
        elevation: 0,
        backgroundColor:
            Color.lerp(AppColors.darkCard, primary, .1) ?? AppColors.darkCard,
        indicatorColor: primary.withValues(alpha: 0.15 / 1.0),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return textTheme.labelMedium?.copyWith(
              color: primary,
              fontWeight: FontWeight.w600,
            );
          }
          return textTheme.labelMedium?.copyWith(
            color: AppColors.darkTextSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(color: primary, size: 24);
          }
          return IconThemeData(
              color: AppColors.darkTextSecondary, size: 24);
        }),
      ),

      inputDecorationTheme: _inputDecorationTheme(colorScheme, isDark: true),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: colorScheme.primary,
        selectionColor: colorScheme.primary.withValues(alpha: 0.35),
        selectionHandleColor: colorScheme.primary,
      ),

      // Divider
      dividerTheme: DividerThemeData(
        color: Color.lerp(AppColors.darkDivider, primary, .1),
        thickness: 1,
        space: 1,
      ),

      // Chip
      chipTheme: ChipThemeData(
        backgroundColor: Color.lerp(AppColors.darkSurface, primary, .1) ??
            AppColors.darkSurface,
        selectedColor: primary.withValues(alpha: 0.2 / 1.0),
        labelStyle: textTheme.labelMedium,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),

      // Text Theme
      textTheme: textTheme.apply(
        bodyColor: AppColors.darkText,
        displayColor: AppColors.darkText,
      ),
    );
  }
}
