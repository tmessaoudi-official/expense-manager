import 'package:material_ui/material_ui.dart';

/// The blue of the doors of Sidi Bou Saïd, on whitewash.
const _door = Color(0xFF1B5A94);
const _saffron = Color(0xFFA84C06);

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
