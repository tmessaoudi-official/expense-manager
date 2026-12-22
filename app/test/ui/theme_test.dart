import 'dart:math';

import 'package:expense_manager/ui/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

double _contrast(Color a, Color b) {
  final (one, two) = (a.computeLuminance(), b.computeLuminance());
  return (max(one, two) + 0.05) / (min(one, two) + 0.05);
}

void main() {
  for (final brightness in Brightness.values) {
    test('$brightness: text and controls reach 4.5 to 1', () {
      final colors = appTheme(brightness).colorScheme;
      final grounds = {
        'surface': colors.surface,
        'surfaceContainerLow': colors.surfaceContainerLow,
        'surfaceContainer': colors.surfaceContainer,
        'surfaceContainerHigh': colors.surfaceContainerHigh,
      };
      final front = {
        'onSurface': colors.onSurface,
        'onSurfaceVariant': colors.onSurfaceVariant,
        'primary': colors.primary,
        'tertiary': colors.tertiary,
        'error': colors.error,
        // The edge of a field.
        'outline': colors.outline,
      };
      grounds.forEach((ground, back) {
        front.forEach((name, color) {
          expect(
            _contrast(color, back),
            greaterThanOrEqualTo(4.5),
            reason: '$name on $ground',
          );
        });
      });
      for (final MapEntry(key: name, value: pair) in {
        'primary': (colors.onPrimary, colors.primary),
        'primaryContainer': (
          colors.onPrimaryContainer,
          colors.primaryContainer,
        ),
        'secondaryContainer': (
          colors.onSecondaryContainer,
          colors.secondaryContainer,
        ),
        'tertiary': (colors.onTertiary, colors.tertiary),
        'errorContainer': (colors.onErrorContainer, colors.errorContainer),
      }.entries) {
        expect(
          _contrast(pair.$1, pair.$2),
          greaterThanOrEqualTo(4.5),
          reason: 'text on $name',
        );
      }
    });
  }
}
