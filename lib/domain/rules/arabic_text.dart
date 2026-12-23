/// Small facts about Qur'anic Arabic text, shared by the timing estimates,
/// basmala detection and search.
library;

/// Harakat, Qur'anic annotation marks, superscript alef and tatweel.
final arabicMarks = RegExp(
  r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]',
);

String stripMarks(String s) => s.replaceAll(arabicMarks, '');

/// Arabic-Indic (٠-٩) and Persian/Urdu (۰-۹) digits as 0-9: what an
/// Arabic or Persian keyboard types, read as the number it means.
String westernDigits(String s) =>
    s.replaceAllMapped(RegExp(r'[\u0660-\u0669\u06F0-\u06F9]'), (m) {
      final c = m[0]!.codeUnitAt(0);
      return String.fromCharCode(0x30 + c - (c >= 0x06F0 ? 0x06F0 : 0x0660));
    });

/// Letters actually written, ignoring marks and spaces.
int letterCount(String s) => stripMarks(s).replaceAll(' ', '').length;

/// Every surah opens with a basmala that isn't one of its verses, except
/// Al-Fatiha (where it is verse 1) and At-Tawbah (which has none).
bool opensWithBasmala(int surah) => surah != 1 && surah != 9;

/// Surahs whose first verse begins with disjointed letters (الم، كهيعص، يس…).
const muqattaatSurahs = {
  2, 3, 7, 10, 11, 12, 13, 14, 15, 19, 20, 26, 27, 28, 29, 30, 31, 32, //
  36, 38, 40, 41, 42, 43, 44, 45, 46, 50, 68,
};

/// Disjointed letters are recited by name, most with a six-count madd, so
/// "الم" takes as long as thirty ordinary letters. Weights are in
/// ordinary-letter units, fitted to quran.com's word timings of nine
/// reciters over 21 surahs (2026-12-23): الم 26 units at the median, المص
/// 46, المر 35, كهيعص 41, حم 16, ص ق ن 15 each. [quick]: as the quickest
/// of them recites.
double spokenLetterWeight(String letter, {bool quick = false}) =>
    switch (letter) {
      'ا' || 'ٱ' || 'أ' => 3,
      'ح' || 'ر' || 'ط' || 'ه' || 'ي' => 4,
      _ => quick ? 8 : 13, // ل م ن ق ص ع س ك ش
    };

/// Formats a verse for copying to the clipboard:
/// `﴿<arabic text>﴾ [<surah name>: <verse number>]`
/// followed optionally by the translation or tafsir on a new line.
String formatVerseForCopy({
  required String surahName,
  required int verseNumber,
  required Iterable<String> words,
  String? translation,
}) {
  final arabicWords = words.join(' ');
  final buffer = StringBuffer()
    ..write('﴿$arabicWords﴾ [$surahName: $verseNumber]');
  if (translation != null && translation.trim().isNotEmpty) {
    buffer.write('\n${translation.trim()}');
  }
  return buffer.toString();
}
