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
import 'package:tilawa/presentation/player/widgets/sleep_button.dart';
import 'package:tilawa/presentation/providers/app_providers.dart';
import 'package:tilawa/presentation/widgets/common/reveal.dart';

/// The whole screen, by keyboard and by screen reader.
void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  late _Player player;
  late ProviderContainer c;

  Future<void> open(
    WidgetTester tester, {
    WindowMode mode = WindowMode.full,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = mode == WindowMode.mini
          ? WindowService.miniSize
          : WindowService.fullSize;
    addTearDown(tester.view.reset);
    player = _Player();
    c = ProviderContainer(
      overrides: [
        playerProvider.overrideWith(() => player),
        settingsRepositoryProvider.overrideWithValue(_Settings()),
        quranRepositoryProvider.overrideWithValue(_Repo()),
        hotkeyServiceProvider.overrideWithValue(HotkeyService()),
        selfUpdaterProvider.overrideWithValue(_Updater()),
        windowServiceProvider.overrideWithValue(
          WindowService()..visible.value = true,
        ),
      ],
    );
    addTearDown(c.dispose);
    c.read(presentedModeProvider.notifier).show(mode);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.of(TilawaColors.night),
          home: const PlayerScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
  }

  /// Lets the screen's own timers run out before the test ends.
  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  }

  bool shown(WidgetTester tester) => tester
      .widgetList<Reveal>(find.byType(Reveal))
      .every((r) => r.show && !r.locked);

  testWidgets('a button gone while another app was in front', (tester) async {
    await open(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    final app = tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    c.read(presentedModeProvider.notifier).show(WindowMode.mini);
    await tester.pump(const Duration(milliseconds: 100));
    app.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    expect(player.toggles, 1);
    await close(tester);
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('the mini view shows its controls to the keyboard', (
    tester,
  ) async {
    await open(tester, mode: WindowMode.mini);
    expect(shown(tester), isFalse);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(shown(tester), isTrue);
    // The mouse coming and going puts them away, and Space plays again.
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(200, 80));
    await tester.pump();
    await mouse.moveTo(const Offset(-50, -50));
    await tester.pump();
    await tester.pump();
    expect(shown(tester), isFalse);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    expect(player.toggles, 1);
    await mouse.removePointer();
    await close(tester);
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('screen readers find play in the mini view', (tester) async {
    final semantics = tester.ensureSemantics();
    await open(tester, mode: WindowMode.mini);
    final play = find.semantics.byLabel(RegExp('^Play'));
    expect(play, findsOne);
    expect(
      play.evaluate().single,
      isSemantics(isButton: true, hasTapAction: true),
    );
    c.read(miniLockProvider.notifier).toggle();
    await tester.pump(const Duration(seconds: 1));
    expect(play, findsNothing, reason: 'locked: clicks pass through');
    await close(tester);
    semantics.dispose();
  });

  testWidgets('and not the player behind an open panel', (tester) async {
    final semantics = tester.ensureSemantics();
    await open(tester);
    final play = find.semantics.byLabel(RegExp('^Play'));
    expect(play, findsOne);
    c.read(panelProvider.notifier).open(PlayerPanel.settings);
    await tester.pump(const Duration(seconds: 1));
    expect(play, findsNothing);
    await close(tester);
    semantics.dispose();
  });

  testWidgets('the timeline tells screen readers where it is', (tester) async {
    final semantics = tester.ensureSemantics();
    await open(tester);
    String value() =>
        find.semantics.byLabel('Position in the surah').evaluate().single.value;
    player.clock.jump(60000);
    await tester.pump();
    expect(value(), '1:00');
    player.clock.jump(300000);
    await tester.pump();
    expect(value(), '5:00');
    await close(tester);
    semantics.dispose();
  });

  testWidgets('the sleep choices are whole in large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await open(tester);
    await tester.tap(find.byType(SleepButton));
    await tester.pump(const Duration(seconds: 1));
    for (final m in SleepButton.minutes) {
      final text = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: find.textContaining('$m'),
          matching: find.byType(RichText),
        ),
      );
      expect(
        text.size.height,
        greaterThanOrEqualTo(text.getMaxIntrinsicHeight(text.size.width)),
      );
    }
    await close(tester);
  });
}

class _Player extends PlayerController {
  int toggles = 0;

  @override
  PlayerState build() => PlayerState(
    surah: 1,
    reciterId: 7,
    loading: false,
    duration: const Duration(minutes: 10),
    verses: [
      for (var v = 1; v <= 7; v++)
        Verse(
          number: v,
          words: [Word(position: 1, text: 'w')],
        ),
    ],
    recitation: Recitation(
      audioUrl: 'x',
      timings: [
        for (var v = 0; v < 7; v++)
          VerseTiming(
            verseNumber: v + 1,
            fromMs: v * 80000,
            toMs: (v + 1) * 80000,
            segments: [WordSegment(1, v * 80000, (v + 1) * 80000)],
          ),
      ],
    ),
  );

  @override
  Future<void> togglePlay() async => toggles++;
  @override
  Future<void> ensureChapters() async {}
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
  @override
  AppSettings load() => const AppSettings();
  @override
  Future<void> save(AppSettings settings) async {}
}
