import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// The blue of the doors of Sidi Bou Saïd, on whitewash.
const _door = Color(0xFF1B5A94);
const _saffron = Color(0xFFA84C06);

/// The phone's own bars, above and below the app. Without this, Android 16
/// draws its back and home buttons in white on a light screen.
SystemUiOverlayStyle systemBars(ThemeData theme) {
  final isLight = theme.brightness == Brightness.light;
  final style = isLight
      ? SystemUiOverlayStyle.dark
      : SystemUiOverlayStyle.light;
  return style.copyWith(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: theme.colorScheme.surfaceContainer,
    systemNavigationBarIconBrightness: isLight
        ? Brightness.dark
        : Brightness.light,
    systemNavigationBarContrastEnforced: false,
  );
}

ThemeData appTheme(Brightness brightness) {
  final isLight = brightness == Brightness.light;
  final base = ColorScheme.fromSeed(
    seedColor: _door,
    tertiary: isLight ? _saffron : const Color(0xFFFFB68A),
    onTertiary: isLight ? Colors.white : const Color(0xFF4A1E00),
    brightness: brightness,
  );
  final colors = isLight
      ? base.copyWith(
          surface: const Color(0xFFFBFAF7),
          surfaceContainer: const Color(0xFFF0EFEA),
          surfaceContainerLow: const Color(0xFFF6F5F1),
          outline: const Color(0xFF5B636D),
        )
      : base.copyWith(
          surface: const Color(0xFF0E141B),
          surfaceContainer: const Color(0xFF18212B),
          surfaceContainerLow: const Color(0xFF131B24),
          outline: const Color(0xFFA0A9B4),
        );
  final theme = ThemeData(colorScheme: colors);
  return theme.copyWith(
    appBarTheme: AppBarTheme(
      backgroundColor: colors.surface,
      centerTitle: false,
      titleTextStyle: theme.textTheme.titleLarge?.copyWith(
        color: colors.onSurface,
        fontSize: 22,
        fontWeight: FontWeight.w600,
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: colors.surfaceContainer,
      // Large text needs more than the one line it is given.
      helperMaxLines: 4,
      errorMaxLines: 4,
      // Small, so as dark as the text it stands over.
      floatingLabelStyle: TextStyle(
        color: colors.onSurface,
        fontWeight: FontWeight.w600,
      ),
      border: UnderlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 48),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(minimumSize: const Size(64, 48)),
    ),
  );
}
