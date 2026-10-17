/// How the pickers match what the user types: case-, punctuation- and
/// diacritic-blind, with Arabic letter variants folded together, so
/// "shuraim", "Ash-Shuraym" and "الشريم" all find the same reciter.
library;

import 'package:tilawa/domain/rules/arabic_text.dart';

final _noise = RegExp(r"[\s\-'`’.,()]+");

String normalizeForSearch(String s) {
  var out = s.toLowerCase().replaceAll(arabicMarks, '');
  out = out
      .replaceAll(RegExp('[أإآٱ]'), 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ة', 'ه')
      .replaceAll('ؤ', 'و')
      .replaceAll('ئ', 'ي');
  // Common transliteration drift: Shuraim/Shuraym, Abdul/Abdel, al-/ash-.
  out = out.replaceAll(_noise, '').replaceAll('y', 'i').replaceAll('e', 'a');
  return out;
}

/// True when every word of [query] appears in one of [fields].
bool matchesSearch(String query, Iterable<String> fields) {
  final words = query
      .trim()
      .split(RegExp(r'\s+'))
      .map(normalizeForSearch)
      .where((w) => w.isNotEmpty);
  if (words.isEmpty) return true;
  final hay = fields.map(normalizeForSearch).join('|');
  return words.every(hay.contains);
}

/// "2:255", "2 255" or "2.255" → (2, 255). Null when it isn't a reference.
(int, int)? parseVerseRef(String s) {
  final m = RegExp(r'^\s*(\d{1,3})\s*[:.\s]\s*(\d{1,3})\s*$').firstMatch(s);
  if (m == null) return null;
  final surah = int.parse(m.group(1)!), verse = int.parse(m.group(2)!);
  if (surah < 1 || surah > 114 || verse < 1) return null;
  return (surah, verse);
}
