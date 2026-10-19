/// The Qur'an as the app sees it: surahs, verses and their words.
library;

import 'package:tilawa/domain/entities/recitation.dart';

class Surah {
  const Surah({
    required this.number,
    required this.nameSimple,
    required this.nameArabic,
    required this.translatedName,
    required this.versesCount,
    required this.revelationPlace,
    required this.bismillahPre,
  });

  final int number;
  final String nameSimple;
  final String nameArabic;
  final String translatedName;
  final int versesCount;
  final String revelationPlace;

  /// Whether the recitation opens with a basmala that isn't verse 1.
  final bool bismillahPre;
}

class Word {
  const Word({
    required this.position,
    required this.text,
    String? textQpc,
    this.meaning,
  }) : textQpc = textQpc ?? text;

  /// 1-based position inside the verse; matches [WordSegment.position].
  final int position;

  /// Standard Unicode Qur'anic text: what copying and searching use.
  final String text;

  /// The same word in King Fahd's encoding (mushaf sukun, attached pause
  /// marks), for fonts drawn for it. Falls back to [text].
  final String textQpc;

  /// Short English gloss, when the source has one.
  final String? meaning;
}

class Verse {
  const Verse({required this.number, required this.words});

  final int number;
  final List<Word> words;
}

/// A verse-by-verse meaning shown under the verse: a translation, or a
/// short tafsir for Arabic readers.
class TranslationSource {
  const TranslationSource({
    required this.id,
    required this.language,
    required this.name,
    this.rtl = false,
    this.tafsir = false,
  });

  /// quran.com resource id (translation or tafsir).
  final int id;

  /// The language's own name: "English", "العربية", "Türkçe".
  final String language;
  final String name;
  final bool rtl;
  final bool tafsir;
}

class Reciter {
  const Reciter({
    required this.id,
    required this.name,
    required this.arabicName,
    this.style,
    this.sync = SyncQuality.words,
  });

  final int id;
  final String name;
  final String arabicName;

  /// Murattal, Mujawwad, Muallim… null when the reciter has one style.
  final String? style;

  /// What the source offers for this reciter, shown before you pick.
  final SyncQuality sync;
}
