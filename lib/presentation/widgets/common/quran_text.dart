import 'package:flutter/painting.dart';
import 'package:tilawa/core/theme/app_typography.dart';

final _waqf = RegExp(r'[ۖ-ۜ]');

/// Qur'anic text as a span in [face], with pause marks (ۖ ۗ ۚ …) enlarged
/// where the face draws them too small to read (as Huda does).
TextSpan quranSpan(String text, TextStyle style, QuranFace face) {
  if (face.waqfScale == 1.0 || !_waqf.hasMatch(text)) {
    return TextSpan(text: text, style: style);
  }
  final big = style.copyWith(fontSize: (style.fontSize ?? 20) * face.waqfScale);
  final children = <TextSpan>[];
  text.splitMapJoin(
    _waqf,
    onMatch: (m) {
      children.add(TextSpan(text: m[0], style: big));
      return '';
    },
    onNonMatch: (s) {
      if (s.isNotEmpty) children.add(TextSpan(text: s, style: style));
      return '';
    },
  );
  return TextSpan(children: children, style: style);
}
