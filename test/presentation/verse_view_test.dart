import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/core/theme/app_typography.dart';
import 'package:tilawa/domain/entities/quran.dart';
import 'package:tilawa/presentation/l10n/gen/app_localizations.dart';
import 'package:tilawa/presentation/player/widgets/verse_view.dart';
import 'package:tilawa/presentation/player/widgets/word_view.dart';

/// The verse is laid out three times (see WordLayer): the faded words are
/// drawn by two copies, each faded as one layer, instead of one layer per
/// word. These check that each word is drawn once, by the right copy.
void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  const verse = Verse(
    number: 7,
    words: [
      Word(position: 1, text: 'بِسْمِ'),
      Word(position: 2, text: 'ٱللَّهِ'),
      Word(position: 3, text: 'ٱلرَّحْمَٰنِ'),
      Word(position: 4, text: 'ٱلرَّحِيمِ'),
    ],
  );

  Future<List<int>> pump(WidgetTester tester, int active) async {
    final taps = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: VerseView(
            verse: verse,
            activeWord: active,
            progress: ValueNotifier(0.5),
            fontSize: 30,
            face: QuranFace.fallback,
            glow: Colors.amber,
            onWordTap: taps.add,
          ),
        ),
      ),
    );
    await tester.pump();
    return taps;
  }

  /// The copies' word views, by layer.
  Map<WordLayer, List<WordView>> copies(WidgetTester tester) {
    final out = <WordLayer, List<WordView>>{};
    for (final w in tester.widgetList<WordView>(find.byType(WordView))) {
      out.putIfAbsent(w.layer, () => []).add(w);
    }
    return out;
  }

  testWidgets('one faded layer per group, not per word', (tester) async {
    await pump(tester, 2);
    final c = copies(tester);
    expect(c.keys, unorderedEquals(WordLayer.values));
    for (final words in c.values) {
      expect(words, hasLength(verse.words.length), reason: 'same layout');
    }
    final night = TilawaColors.night;
    final opacities = tester
        .widgetList<Opacity>(find.byType(Opacity))
        .map((o) => o.opacity)
        .where((o) => o > 0)
        .toList();
    expect(
      opacities,
      unorderedEquals([night.wordPast.a, night.wordUpcoming.a]),
      reason: 'only the two group layers fade; hidden words are opacity 0',
    );
  });

  testWidgets('a group with no words is left out', (tester) async {
    await pump(tester, 0); // not started: every word is upcoming
    expect(copies(tester).keys, isNot(contains(WordLayer.past)));
    await pump(tester, 1 << 20); // all recited
    expect(copies(tester).keys, isNot(contains(WordLayer.upcoming)));
  });

  testWidgets('a click lands once, on the main copy', (tester) async {
    final taps = await pump(tester, 1);
    await tester.tap(find.text('ٱلرَّحِيمِ').first, warnIfMissed: false);
    expect(taps, [4]);
  });
}
