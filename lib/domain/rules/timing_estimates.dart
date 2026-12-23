import 'package:tilawa/domain/entities/quran.dart';
import 'package:tilawa/domain/entities/recitation.dart';
import 'package:tilawa/domain/rules/arabic_text.dart';
import 'package:tilawa/domain/rules/word_pacing.dart';

/// Fallbacks for reciters whose source has fewer timings. A reciter spends
/// roughly proportional time per letter, so letter counts place the light
/// near the voice; the UI labels the result as approximate.

int _letters(String s) => letterCount(s);

/// The opening basmala, in letters, for surahs whose audio starts with one.
const _basmalaLetters = 19;

/// Pause between verses, in letter-equivalents.
const _versePause = 9.0;

/// [SyncQuality.none]: no timings at all. Spread the verses over
/// the audio's [durationMs] by letter count, with a pause after each verse
/// and a basmala up front when [hasBasmala].
Recitation estimateVerseTimings(
  Recitation rec,
  List<Verse> verses,
  int durationMs, {
  required bool hasBasmala,
}) {
  if (verses.isEmpty || durationMs <= 0) return rec;
  final weights = [
    for (final v in verses)
      v.words.fold<int>(0, (a, w) => a + _letters(w.text)) + _versePause,
  ];
  final intro = hasBasmala ? _basmalaLetters + _versePause : 0.0;
  final total = weights.fold(intro, (a, b) => a + b);
  final msPerUnit = durationMs / total;

  var at = intro * msPerUnit;
  final timings = <VerseTiming>[];
  for (var i = 0; i < verses.length; i++) {
    final end = at + weights[i] * msPerUnit;
    timings.add(
      VerseTiming(
        verseNumber: verses[i].number,
        // Verse 1 owns the lead-in so the basmala rule can find it.
        fromMs: i == 0 ? 0 : at.round(),
        toMs: end.round(),
        segments: spreadWords(
          verses[i].words,
          at,
          end - _versePause * msPerUnit,
        ),
      ),
    );
    at = end;
  }
  return Recitation(
    audioUrl: rec.audioUrl,
    timings: timings,
    sync: SyncQuality.none,
  );
}

/// [SyncQuality.verses]: verse windows are known, words aren't. Spread the
/// words inside each verse. Verses that already have segments are kept,
/// unless those count words the text doesn't have: QUL splits "بَعْدَ مَا"
/// (2:181, 13:37) into two words where quran.com has one, and every word
/// after it would light one early.
Recitation withEstimatedWords(
  Recitation rec,
  List<Verse> verses, {
  Map<int, VerseWordShape> shapes = const {},
}) {
  final byNumber = {for (final v in verses) v.number: v};
  bool kept(VerseTiming t) {
    final v = byNumber[t.verseNumber];
    if (v == null) return true;
    return t.segments.isNotEmpty &&
        t.segments.every((s) => s.position <= v.words.length);
  }

  if (rec.timings.every(kept)) return rec;
  return Recitation(
    audioUrl: rec.audioUrl,
    sync: rec.sync,
    foldsBasmala: rec.foldsBasmala,
    timings: [
      for (final t in rec.timings)
        if (kept(t))
          t
        else
          VerseTiming(
            verseNumber: t.verseNumber,
            fromMs: t.fromMs,
            toMs: t.toMs,
            segments: _placeWords(byNumber[t.verseNumber]!, t, shapes),
          ),
    ],
  );
}

List<WordSegment> _placeWords(
  Verse v,
  VerseTiming t,
  Map<int, VerseWordShape> shapes,
) {
  final shape = shapes[v.number];
  final (from, to) = spokenSpan(t.fromMs, t.toMs, shape);
  return spreadWords(v.words, from, to, shape: shape);
}
