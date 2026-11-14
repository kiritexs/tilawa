@Tags(['font-lab'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/core/theme/app_typography.dart';
import 'package:tilawa/data/mappers/quran_mappers.dart';
import 'package:tilawa/data/models/quran_dtos.dart';
import 'package:tilawa/domain/entities/quran.dart';
import 'package:tilawa/presentation/player/widgets/word_view.dart';
import 'package:tilawa/presentation/widgets/common/quran_text.dart';

/// The font lab: renders hard verses (test/font_lab/verses.json) with every
/// bundled Qur'an face, through the app's own mapper and text choice, laid
/// out like the verse stage, with each word's layout box outlined. Ink
/// crossing an outline is a collision.
///
///   flutter test test/font_lab --run-skipped --update-goldens
///
/// writes `test/font_lab/out/<face>-<variant>.png` to look at. Skipped in
/// normal test runs (see dart_test.yaml).
void main() {
  // The fixture's words, through the same DTO and mapper as the app.
  final verses = {
    for (final MapEntry(:key, :value)
        in (jsonDecode(File('test/font_lab/verses.json').readAsStringSync())
                as Map<String, dynamic>)
            .entries)
      key: _verse(value as Map<String, dynamic>),
  };

  // An edited font being worked on (documents/fonts/01-huda-font-plan.md):
  // rendered next to the original when the build script has produced it.
  final candidate = File(_candidatePath);
  final hasCandidate = candidate.existsSync();

  setUpAll(() async {
    for (final (family, path) in [
      ('Tilawa Hafs', 'assets/fonts/Tilawa-Hafs.otf'),
      ('Amiri Quran', 'assets/fonts/AmiriQuran-Regular.ttf'),
      ('Scheherazade New', 'assets/fonts/ScheherazadeNew-Regular.ttf'),
      if (hasCandidate) (_candidateFamily, _candidatePath),
    ]) {
      final bytes = File(path).readAsBytesSync();
      await (FontLoader(
        family,
      )..addFont(Future.value(ByteData.view(bytes.buffer)))).load();
    }
  });

  // Each face as the app shows it, and the edited font if it's built.
  final variants = <(String, QuranFace)>[
    for (final f in QuranFace.all) ('app', f),
    if (hasCandidate)
      (
        'candidate',
        const QuranFace(
          id: 'candidate',
          family: _candidateFamily,
          label: 'Candidate',
          note: '',
          encoding: QuranEncoding.kingFahd,
        ),
      ),
  ];

  for (final (tag, face) in variants) {
    testWidgets('${face.id} · $tag', (tester) async {
      tester.view
        ..physicalSize = const Size(880, 7000)
        ..devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      const fontSize = 34.0;
      final colors = TilawaColors.night;
      final progress = ValueNotifier<double>(1);
      addTearDown(progress.dispose);

      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(extensions: [colors]),
          home: Material(
            type: MaterialType.transparency,
            child: Align(
              alignment: Alignment.topCenter,
              child: RepaintBoundary(
                key: const ValueKey('lab'),
                child: Container(
                  width: 440,
                  color: colors.background,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final MapEntry(:key, :value) in verses.entries) ...[
                        Text(
                          '$key · ${face.label} · $tag',
                          style: TextStyle(
                            fontFamily: 'Scheherazade New',
                            fontSize: 12,
                            color: colors.accent,
                          ),
                        ),
                        Directionality(
                          textDirection: TextDirection.rtl,
                          child: Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: fontSize * 0.26,
                            children: [
                              for (final word in value.words)
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: const Color(0x55FF5A5A),
                                      width: 0.5,
                                    ),
                                  ),
                                  child: WordView(
                                    text: word.textFor(face),
                                    state: WordState.past,
                                    progress: progress,
                                    fontSize: fontSize,
                                    face: face,
                                    glow: colors.accent,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byKey(const ValueKey('lab')),
        matchesGoldenFile('out/${face.id}-$tag.png'),
      );
    });
  }
}

Verse _verse(Map<String, dynamic> j) {
  final uthmani = j['uthmani'] as List;
  final qpc = j['qpc_hafs'] as List;
  return VerseDto.fromJson({
    'verse_number': 0,
    'words': [
      for (var i = 0; i < uthmani.length; i++)
        {
          'position': i + 1,
          'char_type_name': 'word',
          'text_uthmani': uthmani[i],
          'text_qpc_hafs': qpc[i],
        },
    ],
  }).toEntity();
}

/// Where tool/font_lab/build_font.py writes the edited Huda font.
const _candidatePath = 'tool/font_lab/build/Tilawa-Hafs.otf';
const _candidateFamily = 'Tilawa Hafs Candidate';
