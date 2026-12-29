import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tilawa/core/platform/hotkey_service.dart';
import 'package:tilawa/core/platform/self_updater.dart';
import 'package:tilawa/core/platform/window_service.dart';
import 'package:tilawa/core/theme/app_theme.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/domain/entities/app_settings.dart';
import 'package:tilawa/domain/entities/quran.dart';
import 'package:tilawa/domain/entities/recitation.dart';
import 'package:tilawa/domain/repositories/repositories.dart';
import 'package:tilawa/presentation/l10n/l10n.dart';
import 'package:tilawa/presentation/player/providers/player_actions.dart';
import 'package:tilawa/presentation/player/providers/player_controller.dart';
import 'package:tilawa/presentation/player/providers/player_state.dart';
import 'package:tilawa/presentation/player/providers/window_mode.dart';
import 'package:tilawa/presentation/player/screens/player_screen.dart';
import 'package:tilawa/presentation/player/widgets/progress_scrubber.dart';
import 'package:tilawa/presentation/player/widgets/sleep_button.dart';
import 'package:tilawa/presentation/player/widgets/word_view.dart';
import 'package:tilawa/presentation/providers/app_providers.dart';

/// A surah of 100 verses of 5 s after a basmala of 5 s; every word means
/// "(be) to Allah".
PlayerState _playing({bool chapters = true, PlayerProblem? problem}) =>
    PlayerState(
      surah: 2,
      reciterId: 7,
      loading: false,
      problem: problem,
      duration: const Duration(seconds: 505),
      chapters: [
        if (chapters)
          const Surah(
            number: 2,
            nameSimple: 'Al-Baqarah',
            nameArabic: 'البقرة',
            translatedName: 'The Cow',
            versesCount: 100,
            revelationPlace: 'madinah',
            bismillahPre: true,
          ),
      ],
      verses: problem != null
          ? null
          : [
              for (var v = 1; v <= 100; v++)
                Verse(
                  number: v,
                  words: const [
                    Word(
                      position: 1,
                      text: 'لِلَّهِ',
                      meaning: '(be) to Allah',
                    ),
                  ],
                ),
            ],
      recitation: problem != null
          ? null
          : Recitation(
              audioUrl: 'x',
              sync: SyncQuality.words,
              timings: [
                for (var v = 1; v <= 100; v++)
                  VerseTiming(
                    verseNumber: v,
                    fromMs: v * 5000,
                    toMs: (v + 1) * 5000,
                    segments: [WordSegment(1, v * 5000, (v + 1) * 5000)],
                  ),
              ],
            ),
    );

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  late ProviderContainer c;

  Future<void> open(
    WidgetTester t,
    PlayerState s, {
    WindowMode mode = WindowMode.full,
    AppSettings settings = const AppSettings(),
    TilawaColors theme = TilawaColors.night,
    String lang = 'en',
    int ms = 0,
  }) async {
    t.view
      ..devicePixelRatio = 1
      ..physicalSize = mode == WindowMode.overlay
          ? WindowService.overlaySize
          : const Size(900, 700); // the test font is wide
    addTearDown(t.view.reset);
    c = ProviderContainer(
      overrides: [
        playerProvider.overrideWith(() => _Player(s, ms)),
        settingsRepositoryProvider.overrideWithValue(_Settings(settings)),
        quranRepositoryProvider.overrideWithValue(_Repo()),
        hotkeyServiceProvider.overrideWithValue(HotkeyService()),
        selfUpdaterProvider.overrideWithValue(_Updater()),
        windowServiceProvider.overrideWithValue(
          WindowService()..visible.value = true,
        ),
      ],
    );
    addTearDown(c.dispose);
    if (mode == WindowMode.overlay) c.read(overlayProvider.notifier).toggle();
    c.read(presentedModeProvider.notifier).show(mode);
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          locale: Locale(lang),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.of(theme),
          home: const PlayerScreen(),
        ),
      ),
    );
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
  }

  Future<void> close(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 6));
  }

  RenderParagraph paragraph(WidgetTester t, String text) =>
      find
              .byWidgetPredicate(
                (w) => w is RichText && w.text.toPlainText().contains(text),
              )
              .evaluate()
              .first
              .renderObject!
          as RenderParagraph;

  group('the lyrics write in their own colour, whatever the app theme', () {
    for (final theme in [TilawaColors.light, TilawaColors.mushaf]) {
      testWidgets('the basmala, ${theme.id}', (t) async {
        await open(t, _playing(), mode: WindowMode.overlay, theme: theme);
        final color = paragraph(t, 'بِسۡمِ').text.style!.color!;
        expect(color.computeLuminance(), greaterThan(0.9));
        await close(t);
      });

      testWidgets('a problem, ${theme.id}', (t) async {
        await open(
          t,
          _playing(problem: PlayerProblem.offline),
          mode: WindowMode.overlay,
          theme: theme,
        );
        for (final text in ['quran.com', 'Try again']) {
          final color = paragraph(t, text).text.style!.color!;
          expect(color.computeLuminance(), greaterThan(0.9), reason: text);
        }
        await close(t);
      });
    }

    test('dark text gets the light tooltip and accent', () {
      final ink = OverlayStyle.palette(
        text: const Color(0xFF141416),
        plate: const Color(0xFFF4ECDC),
        opacity: 0.75,
      );
      expect(ink.tooltip, TilawaColors.light.tooltip);
      expect(ink.accent, TilawaColors.light.accent);
    });
  });

  testWidgets('"Choose reciter" in the lyrics goes to the player', (t) async {
    await open(
      t,
      _playing(problem: PlayerProblem.missing),
      mode: WindowMode.overlay,
    );
    await t.tap(find.text('Choose reciter'));
    expect(c.read(overlayProvider), OverlayMode.off);
    expect(c.read(panelProvider), PlayerPanel.reciters);
    await close(t);
  });

  testWidgets('an English meaning reads left to right on a word', (t) async {
    await open(t, _playing(), ms: 6000);
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(t.getCenter(find.byType(WordView).first));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    expect(paragraph(t, '(be) to Allah').textDirection, TextDirection.ltr);
    await close(t);
  });

  testWidgets('and under the verse, in the Arabic interface', (t) async {
    await open(
      t,
      _playing(),
      ms: 6000,
      lang: 'ar',
      settings: const AppSettings(showMeaning: true),
    );
    expect(paragraph(t, '(be) to Allah').textDirection, TextDirection.ltr);
    await close(t);
  });

  testWidgets('dragging the timeline names the verse under it', (t) async {
    await open(t, _playing(), ms: 6000);
    final bar = t.getRect(find.byType(ProgressScrubber));
    Offset at(double f) => Offset(bar.left + bar.width * f, bar.top + 25);
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: at(0.2) - const Offset(0, 100));
    addTearDown(mouse.removePointer);
    await mouse.moveTo(at(0.2));
    await t.pump();
    expect(find.text('Verse 20'), findsOneWidget);
    await mouse.down(at(0.2));
    for (final f in [0.3, 0.4, 0.6, 0.8]) {
      await mouse.moveTo(at(f));
      await t.pump();
    }
    expect(find.text('Verse 80'), findsOneWidget);
    // Off the bar and let go: the label goes too.
    await mouse.moveTo(at(0.8) - const Offset(0, 100));
    await t.pump();
    expect(find.text('Verse 80'), findsOneWidget);
    await mouse.up();
    await t.pump();
    expect(find.textContaining(RegExp(r'^Verse \d')), findsNothing);
    await close(t);
  });

  testWidgets('a panel opened by its key closes the sleep choices', (t) async {
    await open(t, _playing(), ms: 6000);
    await t.tap(find.byType(SleepButton));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('End of this surah'), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.keyS);
    await t.pump(const Duration(seconds: 1));
    expect(c.read(panelProvider), PlayerPanel.surahs);
    expect(find.text('End of this surah'), findsNothing);
    await close(t);
  });

  testWidgets('verses can be picked without the surah list', (t) async {
    await open(t, _playing(chapters: false), ms: 6000);
    await t.sendKeyEvent(LogicalKeyboardKey.keyG);
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Verse number (1–100), then Enter'), findsOneWidget);
    await close(t);
  });
}

class _Player extends PlayerController {
  _Player(this.s, this.at);
  final PlayerState s;
  final int at;
  @override
  PlayerState build() {
    clock.jump(at);
    return s;
  }

  @override
  Future<void> ensureChapters() async {}
  @override
  Future<void> seekFraction(double f) async {}
}

class _Updater extends SelfUpdater {
  _Updater() : super(quit: () async {});
  @override
  Future<String> appVersion() async => '1.1.0';
}

class _Repo extends Fake implements QuranRepository {
  @override
  List<Reciter> reciters() => const [];
  @override
  List<TranslationSource> translationSources() => const [];
  @override
  Future<Map<int, String>> translation(int source, int surah) async => {};
}

class _Settings implements SettingsRepository {
  _Settings(this.s);
  final AppSettings s;
  @override
  AppSettings load() => s;
  @override
  Future<void> save(AppSettings settings) async {}
}
