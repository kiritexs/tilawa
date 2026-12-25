import 'package:tilawa/domain/entities/quran.dart';
import 'package:tilawa/domain/entities/recitation.dart';
import 'package:tilawa/domain/repositories/repositories.dart';
import 'package:tilawa/domain/rules/word_pacing.dart';

/// Word shapes learned from the reference reciters for [surah], for
/// placing words inside verse-timed recordings. Empty when unavailable.
///
/// The references are asked for all at once (they were awaited one by one,
/// up to four round trips before a verse-timed surah could start); a
/// reference that fails is just left out. Future.wait keeps their order.
Future<Map<int, VerseWordShape>> referenceShapesFor(
  QuranRepository repo, {
  required List<Verse> verses,
  required int surah,
  required int reciterId,
}) async {
  final refs = await Future.wait([
    for (final id in referenceReciters)
      if (id != reciterId)
        repo
            .recitation(id, surah, toPlay: false)
            .then<Recitation?>((r) => r, onError: (Object _) => null),
  ]);
  return referenceWordShapes(refs.nonNulls.toList(), verses);
}
