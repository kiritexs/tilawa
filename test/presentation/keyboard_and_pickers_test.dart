import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tilawa/core/platform/hotkey_service.dart';
import 'package:tilawa/domain/entities/app_settings.dart';
import 'package:tilawa/domain/entities/player_action.dart';
import 'package:tilawa/domain/entities/quran.dart';
import 'package:tilawa/domain/repositories/repositories.dart';
import 'package:tilawa/presentation/l10n/l10n.dart';
import 'package:tilawa/presentation/library/widgets/surah_picker_panel.dart';
import 'package:tilawa/presentation/library/widgets/verse_picker_panel.dart';
import 'package:tilawa/presentation/player/providers/player_controller.dart';
import 'package:tilawa/presentation/player/providers/player_state.dart';
import 'package:tilawa/presentation/providers/app_providers.dart';
import 'package:tilawa/presentation/settings/widgets/shortcut_field.dart';
import 'package:tilawa/presentation/widgets/common/keyboard_home.dart';
import 'package:tilawa/presentation/widgets/common/pressable.dart';
import 'package:tilawa/presentation/widgets/common/search_field.dart';
import 'package:tilawa/presentation/widgets/common/wheel_stop.dart';

/// The keyboard never goes dead, and the pickers say what they're waiting
/// for (2026-12-23 review).
void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  late _Hotkeys hotkeys;
  setUp(() => hotkeys = _Hotkeys());

  Widget app(
    Widget child, {
    PlayerController Function()? player,
    Locale locale = const Locale('en'),
  }) => ProviderScope(
    overrides: [
      hotkeyServiceProvider.overrideWithValue(hotkeys),
      settingsRepositoryProvider.overrideWithValue(_Settings()),
      if (player != null) playerProvider.overrideWith(player),
    ],
    child: MaterialApp(
      locale: locale,
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: child),
    ),
  );

  group('after a picker closes, the player hears its keys', () {
    for (final how in ['Enter', 'a click on a row', 'a click beside it']) {
      testWidgets(how, (tester) async {
        var space = 0;
        final open = ValueNotifier(false);
        await tester.pumpWidget(
          app(
            CallbackShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.space): () => space++,
              },
              child: KeyboardHome(
                child: ValueListenableBuilder(
                  valueListenable: open,
                  builder: (_, o, _) => !o
                      ? const SizedBox.expand()
                      : Column(
                          children: [
                            SearchField(
                              hint: '',
                              onChanged: (_) {},
                              onSubmit: () => open.value = false,
                            ),
                            Pressable(
                              onTap: () => open.value = false,
                              child: const Text('row'),
                            ),
                            const Expanded(child: SizedBox.expand()),
                          ],
                        ),
                ),
              ),
            ),
          ),
        );
        open.value = true;
        await tester.pumpAndSettle();
        final field = tester.widget<EditableText>(find.byType(EditableText));
        expect(field.focusNode.hasFocus, isTrue, reason: 'focus on open');
        switch (how) {
          case 'Enter':
            await tester.testTextInput.receiveAction(TextInputAction.done);
          case 'a click on a row':
            await tester.tap(find.text('row'), kind: PointerDeviceKind.mouse);
          default:
            await tester.tapAt(
              const Offset(300, 500),
              kind: PointerDeviceKind.mouse,
            );
        }
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        expect(space, 1);
      }, variant: TargetPlatformVariant.only(TargetPlatform.windows));
    }
  });

  testWidgets('a button takes Tab, Enter and Space, and says what it is', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    var pressed = 0, player = 0;
    await tester.pumpWidget(
      app(
        CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.space): () => player++,
          },
          child: Pressable(
            onTap: () => pressed++,
            selected: true,
            child: const Text('Night'),
          ),
        ),
      ),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    expect((pressed, player), (2, 0));
    expect(
      tester.getSemantics(find.text('Night')),
      isSemantics(
        label: 'Night',
        isButton: true,
        isSelected: true,
        isFocusable: true,
        hasTapAction: true,
      ),
    );
    semantics.dispose();
  });

  group('recording a shortcut', () {
    testWidgets('closing Settings meanwhile gives the hotkeys back', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(const ShortcutField(action: PlayerAction.playPause)),
      );
      await tester.tap(find.byType(ShortcutField));
      await tester.pump();
      expect(hotkeys.paused, 1);
      await tester.pumpWidget(app(const SizedBox()));
      expect(tester.takeException(), isNull);
      expect(hotkeys.paused, 0);
    });

    testWidgets('and going straight to another keeps them paused', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          const Column(
            children: [
              ShortcutField(action: PlayerAction.playPause),
              ShortcutField(action: PlayerAction.toggleOverlay),
            ],
          ),
        ),
      );
      await tester.tap(find.byType(ShortcutField).first);
      await tester.pump();
      await tester.tap(find.byType(ShortcutField).last);
      await tester.pump();
      expect(hotkeys.paused, 1);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(hotkeys.paused, 0);
    });
  });

  group('the surah picker', () {
    testWidgets('without the list, says so and tries again', (tester) async {
      final player = _Listless();
      await tester.pumpWidget(
        app(SurahPickerPanel(onClose: () {}), player: () => player),
      );
      await tester.pump();
      expect(player.asked, 1, reason: 'asked for when opened');
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      player.fail();
      await tester.pump();
      expect(find.text("Couldn't load the list of surahs"), findsOneWidget);
      await tester.tap(find.text('Try again'));
      expect(player.asked, 2);
      await tester.pumpWidget(
        app(const SizedBox(), player: () => player),
      ); // threw on closing
      expect(tester.takeException(), isNull);
    });

    testWidgets('an arrow held down keeps moving', (tester) async {
      await tester.pumpWidget(
        app(SurahPickerPanel(onClose: () {}), player: _InSurah2.new),
      );
      await tester.pumpAndSettle();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      final marked = tester
          .widgetList<Pressable>(find.byType(Pressable))
          .where((p) => p.highlighted);
      expect(marked, hasLength(1));
      expect(
        find.descendant(
          of: find.byWidget(marked.single),
          matching: find.text('Surah 3'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('names the surah in Arabic in the Arabic interface', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          SurahPickerPanel(onClose: () {}),
          player: _InSurah2.new,
          locale: const Locale('ar'),
        ),
      );
      await tester.pump();
      await tester.enterText(find.byType(TextField), '2:5');
      await tester.pump();
      expect(find.text('الانتقال إلى البقرة، الآية 5'), findsOneWidget);
    });
  });

  testWidgets('a verse the surah does not have gets a message', (tester) async {
    await tester.pumpWidget(
      app(VersePickerPanel(onClose: () {}), player: _InSurah2.new),
    );
    await tester.pump();
    await tester.enterText(find.byType(TextField), '300');
    await tester.pump();
    expect(find.text('That surah has fewer verses'), findsOneWidget);
  });

  testWidgets('at the end of a scrolling text the wheel is still its own', (
    tester,
  ) async {
    var volume = 0;
    await tester.pumpWidget(
      app(
        Listener(
          onPointerSignal: (e) => GestureBinding.instance.pointerSignalResolver
              .register(e, (_) => volume++),
          child: WheelStop(
            child: SizedBox(
              height: 100,
              child: SingleChildScrollView(
                child: Container(height: 130, color: Colors.red),
              ),
            ),
          ),
        ),
      ),
    );
    final mouse = TestPointer(1, PointerDeviceKind.mouse)
      ..hover(const Offset(50, 50));
    for (var i = 0; i < 4; i++) {
      await tester.sendEventToBinding(mouse.scroll(const Offset(0, 40)));
    }
    expect(volume, 0);
  });
}

class _Hotkeys extends HotkeyService {
  int paused = 0;
  @override
  Future<void> suspend() async => paused++;
  @override
  Future<void> resume() async => paused--;
}

class _Settings implements SettingsRepository {
  @override
  AppSettings load() => const AppSettings();
  @override
  Future<void> save(AppSettings settings) async {}
}

class _Listless extends PlayerController {
  int asked = 0;

  @override
  PlayerState build() => const PlayerState(surah: 2, reciterId: 7);

  @override
  Future<void> ensureChapters() async => asked++;

  void fail() => state = state.copyWith(chaptersFailed: true);
}

class _InSurah2 extends PlayerController {
  @override
  PlayerState build() => PlayerState(
    surah: 2,
    reciterId: 7,
    loading: false,
    chapters: [
      for (var i = 1; i <= 114; i++)
        Surah(
          number: i,
          nameSimple: i == 2 ? 'Al-Baqarah' : 'Surah $i',
          nameArabic: i == 2 ? 'البقرة' : 'سورة',
          translatedName: '',
          versesCount: i == 2 ? 286 : 7,
          revelationPlace: '',
          bismillahPre: true,
        ),
    ],
  );
}
