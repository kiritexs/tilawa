/// How the pickers match what the user types: case-, punctuation- and
/// diacritic-blind, with Arabic letter variants folded together, so
/// "shuraim", "Ash-Shuraym" and "الشريم" all find the same reciter, what a
/// Persian or Urdu keyboard types counts as the Arabic letter it stands for
/// ("یس", "الکهف"), and Arabic-Indic digits as the digits they are ("١٨" is
/// 18).
library;

import 'package:tilawa/domain/rules/arabic_text.dart';

final _noise = RegExp(r"[\s\-'`’.,()]+");

String normalizeForSearch(String s) {
  var out = westernDigits(s).toLowerCase().replaceAll(arabicMarks, '');
  out = out
      .replaceAll(RegExp('[أإآٱ]'), 'ا')
      .replaceAll(RegExp('[ىیے]'), 'ي')
      .replaceAll('ک', 'ك')
      .replaceAll(RegExp('[ةہھەۀ]'), 'ه')
      .replaceAll('ؤ', 'و')
      .replaceAll('ئ', 'ي');
  // Common transliteration drift: Shuraim/Shuraym, Naser/Nasar.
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

/// A typed whole number, in any digits; null when [s] isn't one.
int? parseNumber(String s) => int.tryParse(westernDigits(s.trim()));

/// "2:255", "2 255" or "2.255" → (2, 255), in any digits ("٢:٢٥٥"), and
/// with the Arabic decimal separator or comma ("٢٫٢٥٥", "٢،٢٥٥"). Null
/// when it isn't a reference.
(int, int)? parseVerseRef(String s) {
  final m = RegExp(r'^\s*(\d{1,3})\s*[:.\s\u066B\u060C]\s*(\d{1,3})\s*$')
      .firstMatch(westernDigits(s));
  if (m == null) return null;
  final surah = int.parse(m.group(1)!), verse = int.parse(m.group(2)!);
  if (surah < 1 || surah > 114 || verse < 1) return null;
  return (surah, verse);
}
