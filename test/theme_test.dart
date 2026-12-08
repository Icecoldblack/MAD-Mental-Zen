import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mental_zen/theme.dart';

/// WCAG contrast ratio between two colors.
double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
}

void main() {
  for (final winter in [false, true]) {
    group(winter ? 'winter theme' : 'sunset theme', () {
      final s = AppTheme.light(winter: winter).colorScheme;

      test('main text is readable on backgrounds and cards (4.5:1+)', () {
        expect(contrast(s.onSurface, s.surface), greaterThanOrEqualTo(4.5));
        expect(contrast(s.onSurface, s.surfaceContainer), greaterThanOrEqualTo(4.5));
        expect(contrast(s.onSurfaceVariant, s.surfaceContainer), greaterThanOrEqualTo(4.5));
      });

      test('button and selected chip text is readable (4.5:1+)', () {
        expect(contrast(s.onPrimary, s.primary), greaterThanOrEqualTo(4.5));
        expect(contrast(s.onPrimaryContainer, s.primaryContainer), greaterThanOrEqualTo(4.5));
        expect(contrast(s.onErrorContainer, s.errorContainer), greaterThanOrEqualTo(4.5));
      });
    });
  }

  test('uses the brand palette', () {
    final s = AppTheme.light().colorScheme;
    expect(s.primary, Palette.deep);
    expect(s.surface, Palette.cream);
    expect(s.primaryContainer, Palette.peach);
    expect(s.outline, Palette.slate);
  });
}
