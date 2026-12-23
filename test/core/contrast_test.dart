import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tilawa/core/theme/app_tokens.dart';

/// Every text colour on every surface it's written on, in each theme:
/// 4.5:1 at least (WCAG AA). The small grey text was 2.4 to 3.5
/// (2026-12-23 review).
void main() {
  double ratio(Color text, Color surface) {
    final a = Color.alphaBlend(text, surface).computeLuminance();
    final b = surface.computeLuminance();
    return (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05);
  }

  for (final c in TilawaColors.all) {
    final panel = Color.alphaBlend(c.panel, c.background);
    final surfaces = {
      'the window': c.background,
      'a chosen chip': Color.alphaBlend(c.glassStrong, c.background),
      'a panel': panel,
      'a row under the cursor': Color.alphaBlend(c.glass, panel),
      'a chosen row': Color.alphaBlend(c.glassStrong, panel),
      'a tooltip': Color.alphaBlend(c.tooltip, c.background),
    };
    final texts = {
      'primary': c.textPrimary,
      'secondary': c.textSecondary,
      'tertiary': c.textTertiary,
      'accent': c.accent,
      for (final (i, p) in SurahPalette.all.indexed) 'glow $i': c.glowFor(p),
    };
    test('${c.id}: text is readable', () {
      final faint = [
        for (final MapEntry(key: t, value: text) in texts.entries)
          for (final MapEntry(key: s, value: surface) in surfaces.entries)
            if (ratio(text, surface) < 4.5)
              '$t on $s: ${ratio(text, surface).toStringAsFixed(2)}',
      ];
      expect(faint, isEmpty);
    });
  }
}
