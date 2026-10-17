import 'package:tilawa/domain/entities/quran.dart';
import 'package:tilawa/domain/entities/recitation.dart';
import 'package:tilawa/domain/repositories/repositories.dart';
import 'package:tilawa/domain/rules/word_pacing.dart';

/// Word shapes learned from the reference reciters for [surah], for
/// placing words inside verse-timed recordings. Empty when unavailable.
Future<Map<int, VerseWordShape>> referenceShapesFor(
  QuranRepository repo, {
  required List<Verse> verses,
  required int surah,
  required int reciterId,
}) async => referenceWordShapes([
  for (final id in referenceReciters)
    if (id != reciterId)
      ?await repo
          .recitation(id, surah)
          .then<Recitation?>((r) => r, onError: (Object _) => null),
], verses);
