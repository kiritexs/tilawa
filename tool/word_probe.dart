// ignore_for_file: avoid_print
// Dev probe: inside known verse windows, how well do we place words?
// Scores letter-count spreading against reference word shapes, using
// reciters that have exact word timings as the truth (each is left out of
// the references while it's being scored).
//   dart run tool/word_probe.dart 10:36 4:67 5:18 …
import 'dart:io';

import 'package:tilawa/core/network/api_client.dart';
import 'package:tilawa/data/datasources/remote/quran_remote_data_source.dart';
import 'package:tilawa/data/repositories/quran_repository_impl.dart';
import 'package:tilawa/domain/entities/recitation.dart';
import 'package:tilawa/domain/rules/timeline.dart';
import 'package:tilawa/domain/rules/word_pacing.dart';

Future<void> main(List<String> args) async {
  final repo = QuranRepositoryImpl(
    QuranRemoteDataSource(ApiClient(baseUrl: 'https://api.quran.com/api/v4')),
  );
  for (final a in args) {
    final [r, s] = a.split(':').map(int.parse).toList();
    final verses = await repo.verses(s);
    final truth = await repo.recitation(r, s);
    final refs = [
      for (final id in referenceReciters)
        if (id != r) await repo.recitation(id, s),
    ];
    final shapes = referenceWordShapes(refs, verses);
    final byNum = {for (final v in verses) v.number: v};
    var wrongLetters = 0, wrongShapes = 0, total = 0;
    for (final t in truth.timings) {
      final v = byNum[t.verseNumber];
      if (v == null || t.segments.isEmpty) continue;
      VerseTiming place(VerseWordShape? shape) {
        final (from, to) = spokenSpan(t.fromMs, t.toMs, shape);
        return VerseTiming(
          verseNumber: t.verseNumber,
          fromMs: t.fromMs,
          toMs: t.toMs,
          segments: spreadWords(v.words, from, to, shape: shape),
        );
      }

      final letters = place(null), shaped = place(shapes[t.verseNumber]);
      for (
        var ms = t.segments.first.startMs;
        ms < t.segments.last.endMs;
        ms += 20
      ) {
        final w = wordAt(t, ms).$1;
        total++;
        if (wordAt(letters, ms).$1 != w) wrongLetters++;
        if (wordAt(shaped, ms).$1 != w) wrongShapes++;
      }
    }
    String pct(int x) => '${(x * 100 / total).toStringAsFixed(1)}%';
    print(
      '$a  wrong word: letters ${pct(wrongLetters)}  '
      '→ reference shapes ${pct(wrongShapes)}',
    );
  }
  exit(0);
}
