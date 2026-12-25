import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tilawa/core/errors/failure.dart';
import 'package:tilawa/core/platform/audio_engine.dart';
import 'package:tilawa/core/platform/window_service.dart';
import 'package:tilawa/domain/entities/app_settings.dart';
import 'package:tilawa/domain/entities/quran.dart';
import 'package:tilawa/domain/entities/recitation.dart';
import 'package:tilawa/domain/repositories/repositories.dart';
import 'package:tilawa/domain/rules/hifz.dart';
import 'package:tilawa/presentation/player/providers/player_controller.dart';
import 'package:tilawa/presentation/player/providers/player_state.dart';
import 'package:tilawa/presentation/player/providers/sleep_controller.dart';
import 'package:tilawa/presentation/player/widgets/playback_time.dart';
import 'package:tilawa/presentation/player/widgets/translation_line.dart';
import 'package:tilawa/presentation/providers/app_providers.dart';
import 'package:tilawa/presentation/settings/providers/settings_controller.dart';

/// What the 2026-12-23 review found in the player, and what the review of
/// its fixes found in those.
void main() {
  late _Engine engine;
  late _Repo repo;
  late _Settings saved;

  ProviderContainer make(AppSettings s) {
    saved = _Settings(s);
    final c = ProviderContainer(
      overrides: [
        audioEngineProvider.overrideWithValue(engine),
        quranRepositoryProvider.overrideWithValue(repo),
        settingsRepositoryProvider.overrideWithValue(saved),
        windowServiceProvider.overrideWithValue(
          WindowService()..visible.value = true,
        ),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  Future<void> settle() async {
    for (var i = 0; i < 10; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  Future<ProviderContainer> opened(AppSettings s) async {
    final c = make(s);
    c.read(playerProvider);
    await settle();
    return c;
  }

  Future<void> sleepNow(ProviderContainer c) async {
    final sleep = c.read(sleepProvider.notifier)..inMinutes(1);
    final later = DateTime.now().add(const Duration(minutes: 5));
    sleep.now = () => later;
    await Future<void>.delayed(const Duration(milliseconds: 650));
    expect(c.read(sleepProvider), isNull, reason: 'the timer ran out');
  }

  setUp(() {
    engine = _Engine();
    repo = _Repo();
  });

  group('the sleep timer stays stopped', () {
    test("when it runs out in the listener's turn", () async {
      final c = await opened(const AppSettings(surah: 2));
      engine.emitPlaying(true);
      await c
          .read(playerProvider.notifier)
          .startHifz(
            const HifzPlan(
              surah: 2,
              fromVerse: 1,
              toVerse: 3,
              verseRepeats: 1,
              rangeRepeats: 0,
              gap: HifzGap.recite,
            ),
          );
      await Future<void>.delayed(const Duration(milliseconds: 650));
      engine.emitPosition(990);
      await settle();
      expect(c.read(playerProvider).hifzWaiting, isTrue);
      await sleepNow(c);
      expect(engine.playing_, isFalse);
      await Future<void>.delayed(const Duration(milliseconds: 1800));
      expect(engine.playing_, isFalse, reason: 'the turn ended: still asleep');
      expect(c.read(playerProvider).hifzWaiting, isFalse);
    });

    test('when it runs out while a surah loads', () async {
      final c = await opened(const AppSettings(surah: 2));
      repo.gate = Completer<void>();
      unawaited(c.read(playerProvider.notifier).load(3));
      await settle();
      await sleepNow(c);
      repo.gate!.complete();
      await settle();
      expect(engine.opened, ('rec-7-3', 0, false));
    });
  });

  test('play and pause pressed while a surah loads are kept', () async {
    final c = await opened(const AppSettings(surah: 2));
    final player = c.read(playerProvider.notifier);
    for (final (press, plays) in <(Future<void> Function(), bool)>[
      (() async {}, true),
      (player.pause, false),
      // The button shows Pause meanwhile, so that's what it does…
      (player.togglePlay, false),
      // …and pressed again, Play.
      (
        () async {
          await player.togglePlay();
          await player.togglePlay();
        },
        true,
      ),
      (
        () async {
          await player.pause();
          await player.play();
        },
        true,
      ),
    ]) {
      repo.gate = Completer<void>();
      unawaited(player.load(3));
      await settle();
      expect(c.read(playerProvider).showsPlaying, isTrue);
      await press();
      expect(c.read(playerProvider).showsPlaying, plays);
      repo.gate!.complete();
      await settle();
      expect(engine.opened, ('rec-7-3', 0, plays));
    }
  });

  group('a load that fails', () {
    test('keeps the verse that was asked for, and Play tries again', () async {
      final c = await opened(const AppSettings(surah: 2));
      final player = c.read(playerProvider.notifier);
      repo
        ..fail = true
        ..verseCount = 250;
      await player.jumpTo(3, 200);
      final p = c.read(playerProvider);
      expect(p.problem, PlayerProblem.offline);
      expect((p.surah, p.verseNumber, p.ready), (3, 200, false));

      repo.fail = false;
      await player.togglePlay();
      await settle();
      expect(engine.opened, ('rec-7-3', 199000, true));
      expect(c.read(playerProvider).problem, isNull);
    });

    test("can't let the old one sound when the listener's turn ends", () async {
      final c = await opened(const AppSettings(surah: 2));
      final player = c.read(playerProvider.notifier);
      engine.emitPlaying(true);
      await player.startHifz(
        const HifzPlan(surah: 2, fromVerse: 1, toVerse: 3, gap: HifzGap.recite),
      );
      await Future<void>.delayed(const Duration(milliseconds: 650));
      engine.emitPosition(990);
      await settle();
      expect(c.read(playerProvider).hifzWaiting, isTrue);
      repo.fail = true;
      await player.selectReciter(9);
      expect(c.read(playerProvider).problem, PlayerProblem.offline);
      await Future<void>.delayed(const Duration(milliseconds: 2300));
      expect(engine.playing_, isFalse);
      engine.emitPlaying(true); // or by opening late
      await settle();
      expect(engine.playing_, isFalse);
    });

    test('an error of the old recording is not the new one\'s', () async {
      final c = await opened(const AppSettings(surah: 2));
      repo.gate = Completer<void>();
      unawaited(c.read(playerProvider.notifier).load(3));
      await settle();
      engine
        ..playing_ = false
        ..emitError('the old stream went away');
      repo.gate!.complete();
      await settle();
      expect(c.read(playerProvider).problem, isNull);
      expect(c.read(playerProvider).ready, isTrue);
    });
  });

  test('previous before the list of surahs is here: the last verse', () async {
    repo.failChapters = true;
    final c = await opened(const AppSettings(surah: 3));
    expect(c.read(playerProvider).chapters, isEmpty);
    await c.read(playerProvider.notifier).prevVerse();
    expect(c.read(settingsProvider).surah, 2);
    expect(c.read(settingsProvider).verse, 286);
  });

  test('previous pressed again while the longer surah before loads', () async {
    final c = await opened(const AppSettings(surah: 4));
    repo.gate = Completer<void>();
    final player = c.read(playerProvider.notifier);
    unawaited(player.load(3, startVerse: 7, autoplay: false));
    await settle();
    await player.prevVerse(); // threw a RangeError
    repo.gate!.complete();
  });

  test('a late recording the listener moved on from is silenced', () async {
    final c = await opened(const AppSettings(surah: 2));
    repo.gate = Completer<void>();
    unawaited(c.read(playerProvider.notifier).load(3));
    await settle();
    engine.emitPlaying(true); // surah 2 only starts to sound now
    await settle();
    expect(engine.playing_, isFalse);
    repo.gate!.complete();
  });

  test('a seek before the recording opened is made once it has', () async {
    final c = await opened(const AppSettings(surah: 2));
    await c.read(playerProvider.notifier).seekToVerse(2);
    engine.at(0); // mpv drops a seek before the file is open
    engine.seeks.clear();
    engine.emitDuration(3000);
    expect(engine.seeks, [2000]);
    engine.emitDuration(3001);
    expect(engine.seeks, [2000], reason: 'once');
  });

  group('a finished file', () {
    test('far from its end is a lost connection, not the end', () async {
      final c = await opened(const AppSettings(surah: 2));
      repo.verseCount = 100;
      await c.read(playerProvider.notifier).load(3);
      engine
        ..emitDuration(100000)
        ..emitPosition(20000)
        ..emitCompleted();
      await settle();
      expect(c.read(playerProvider).problem, PlayerProblem.offline);
      expect(c.read(playerProvider).surah, 3);
      expect(c.read(playerProvider).verseNumber, 21);
      expect(c.read(playerProvider).canPractise, isFalse);
      // Choosing a verse loads it anew, not behind the message.
      await c.read(playerProvider.notifier).jumpTo(3, 30);
      expect(engine.opened, ('rec-7-3', 29000, true));
      expect(c.read(playerProvider).problem, isNull);
    });

    test('in its last verse is the end, whatever its length says', () async {
      final c = await opened(const AppSettings(surah: 2));
      repo.verseCount = 100;
      await c.read(playerProvider.notifier).load(3);
      engine
        ..emitDuration(115000) // a bitrate estimate, too long
        ..emitPosition(99500)
        ..emitCompleted();
      await settle();
      expect(c.read(playerProvider).surah, 4);
    });
  });

  group('an error before the first sound', () {
    testWidgets('that mpv gets past is no problem', (tester) async {
      final c = make(const AppSettings(surah: 2));
      c.read(playerProvider);
      await tester.pump();
      await c.read(playerProvider.notifier).play();
      engine
        ..emitDuration(3000)
        ..emitError('Error decoding audio.');
      expect(c.read(playerProvider).problem, isNull);
      engine.emitPosition(200);
      await tester.pump(const Duration(seconds: 5));
      expect(c.read(playerProvider).problem, isNull);
      expect(c.read(playerProvider).playing, isTrue);
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('that stays silent is one, and nothing plays on', (
      tester,
    ) async {
      final c = make(const AppSettings(surah: 2));
      c.read(playerProvider);
      await tester.pump();
      await c.read(playerProvider.notifier).play();
      engine
        ..emitDuration(3000)
        ..emitError('Error decoding audio.');
      await tester.pump(const Duration(seconds: 5));
      expect(c.read(playerProvider).problem, PlayerProblem.server);
      expect(engine.playing_, isFalse);
      engine.emitCompleted();
      await tester.pump(const Duration(seconds: 2));
      expect(c.read(playerProvider).surah, 2, reason: 'not on to the next');
    });

    test('on a file that never opened is one at once', () async {
      final c = await opened(const AppSettings(surah: 2));
      await c.read(playerProvider.notifier).play();
      engine.emitError('Failed to open rec-7-2.');
      expect(c.read(playerProvider).problem, PlayerProblem.server);
      await settle();
      expect(engine.playing_, isFalse);
    });
  });

  group('the play button', () {
    test('shows Pause from the choice to the sound, without a gap', () async {
      final c = await opened(const AppSettings(surah: 2));
      final player = c.read(playerProvider.notifier);
      engine.openGate = Completer<void>();
      unawaited(player.load(3));
      final shown = <bool>[];
      c.listen(playerProvider, (_, p) => shown.add(p.showsPlaying));
      await settle();
      expect(c.read(playerProvider).loading, isFalse);
      engine.openGate!.complete();
      await settle();
      engine.emitPosition(200);
      expect(c.read(playerProvider).busy, isFalse);
      expect(shown.toSet(), {true});
    });

    test('shows Play after a load that fails', () async {
      final c = await opened(const AppSettings(surah: 2));
      engine.emitDuration(3000);
      repo.fail = true;
      await c.read(playerProvider.notifier).load(3);
      final p = c.read(playerProvider);
      expect((p.showsPlaying, p.busy), (false, false));
      expect(p.duration, Duration.zero, reason: "not the old surah's");
      expect(c.read(playerProvider.notifier).clock.ms, 0);
    });

    for (final pressed in [false, true]) {
      testWidgets('shows Pause while an untimed surah finds its verse; '
          '${pressed ? 'pressed, it stays silent' : 'it plays'}', (
        tester,
      ) async {
        final c = make(const AppSettings(surah: 2));
        c.read(playerProvider);
        await tester.pump();
        repo.untimed = true;
        final player = c.read(playerProvider.notifier);
        await player.load(3, startVerse: 2);
        expect(engine.opened, ('rec-7-3', 0, false));
        expect(c.read(playerProvider).showsPlaying, isTrue);
        expect(c.read(playerProvider).busy, isTrue);
        if (pressed) await player.togglePlay();
        expect(c.read(playerProvider).showsPlaying, !pressed);
        engine.emitDuration(60000);
        await tester.pump(const Duration(seconds: 2));
        expect(engine.playing_, !pressed);
        expect(engine.seeks, isNotEmpty);
      });
    }
  });

  group('an untimed recording that stops', () {
    Future<ProviderContainer> stoppedAt(int ms) async {
      final c = await opened(const AppSettings(surah: 2));
      repo.untimed = true;
      await c.read(playerProvider.notifier).load(3);
      engine
        ..emitDuration(3600000)
        ..emitPosition(ms)
        ..emitCompleted();
      await settle();
      return c;
    }

    test('before half is lost, and tried again where it was', () async {
      final c = await stoppedAt(1500000);
      expect(c.read(playerProvider).problem, PlayerProblem.offline);
      repo.fail = true;
      await c.read(playerProvider.notifier).retry();
      repo.fail = false;
      await c.read(playerProvider.notifier).togglePlay();
      final (url, at, plays) = engine.opened!;
      expect((url, plays), ('rec-7-3', true));
      expect(at, closeTo(1500000, 1000));
    });

    test('and again, when that try fails to open too', () async {
      final c = await stoppedAt(1500000);
      final player = c.read(playerProvider.notifier);
      await player.retry();
      expect(engine.opened!.$2, closeTo(1500000, 1000));
      // What mpv says for one failed open, a millisecond apart.
      engine
        ..emitPlaying(false)
        ..emitError('tcp: Failed to resolve hostname')
        ..emitError('Failed to open rec-7-3.');
      await settle();
      expect(c.read(playerProvider).problem, isNotNull);
      await player.retry();
      expect(engine.opened!.$2, closeTo(1500000, 1000));
    });

    test('but another verse starts at its own place', () async {
      final c = await stoppedAt(1500000);
      await c.read(playerProvider.notifier).jumpTo(3, 1);
      expect(engine.opened, ('rec-7-3', 0, true));
    });

    test('later is the end: its length was an estimate', () async {
      final c = await stoppedAt(3000000);
      expect(c.read(playerProvider).surah, 4);
    });
  });

  test('a dropped stream reopens as quickly as it opened', () async {
    repo.evenBitrate = true;
    final c = await opened(const AppSettings(surah: 2, verse: 2));
    expect(engine.even, isTrue);
    engine
      ..emitDuration(3000)
      ..emitPlaying(false)
      ..emitError('tcp: ffurl_read returned 0xffffff99')
      ..even = null;
    await c.read(playerProvider.notifier).play();
    expect(engine.opened, ('rec-7-2', 1000, true));
    expect(engine.even, isTrue);
  });

  test('a jump inside the surah is where it resumes', () async {
    final c = await opened(const AppSettings(surah: 2));
    final player = c.read(playerProvider.notifier);
    await player.seekToVerse(2);
    await c.read(settingsRepositoryProvider).save(saved.s);
    await Future<void>.delayed(const Duration(milliseconds: 550));
    expect(saved.s.verse, 3);
    await player.seekFraction(0); // no length yet: nothing
    engine.emitDuration(3000);
    await player.seekFraction(0.5);
    expect(c.read(playerProvider).verseIndex, 1);
    await Future<void>.delayed(const Duration(milliseconds: 550));
    expect(saved.s.verse, 2);
  });

  testWidgets('moving while paused moves what is shown', (tester) async {
    final c = make(const AppSettings(surah: 2));
    await tester.runAsync(() async {
      c.read(playerProvider);
      await settle();
    });
    engine.emitDuration(3000);
    late ValueListenable<int> time;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: PlaybackTime(
          child: Builder(
            builder: (context) {
              time = PlaybackTime.of(context);
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    final player = c.read(playerProvider.notifier);
    await player.nextVerse();
    expect(time.value, 1000);
    await player.seekFraction(0.4); // still verse 2: no other change
    expect(time.value, 1200);
    await tester.pump(const Duration(seconds: 2));
  });

  test(
    "a translation belongs to its surah while the next one's loads",
    () async {
      final c = await opened(const AppSettings(surah: 2, translationId: 1));
      c.listen(surahTranslationProvider, (_, _) {});
      await settle();
      expect(c.read(surahTranslationProvider)[1], 'meaning 2:1');
      repo.translationGate = Completer<void>();
      await c.read(playerProvider.notifier).load(3);
      await settle();
      expect(c.read(surahTranslationProvider)[1], isNull);
      repo.translationGate!.complete();
      await settle();
      expect(c.read(surahTranslationProvider)[1], 'meaning 3:1');
    },
  );

  test('the surah list comes on its own, and can be asked for again', () async {
    repo
      ..missingSurah = 2
      ..failChapters = true;
    final c = await opened(const AppSettings(surah: 2));
    expect(c.read(playerProvider).problem, PlayerProblem.missing);
    expect(c.read(playerProvider).chaptersFailed, isTrue);
    repo.failChapters = false;
    await c.read(playerProvider.notifier).ensureChapters();
    expect(c.read(playerProvider).chapters, hasLength(114));
    expect(c.read(playerProvider).chaptersFailed, isFalse);
  });
}

class _Settings implements SettingsRepository {
  _Settings(this.s);
  AppSettings s;
  @override
  AppSettings load() => s;
  @override
  Future<void> save(AppSettings settings) async => s = settings;
}

class _Repo implements QuranRepository {
  bool fail = false, failChapters = false, untimed = false;
  bool evenBitrate = false;
  int? missingSurah;
  int verseCount = 3;
  Completer<void>? gate, translationGate;

  void _check() => fail ? throw const UnreachableFailure() : null;

  @override
  Future<List<Surah>> chapters() async {
    _check();
    if (failChapters) throw const UnreachableFailure();
    return [
      for (var i = 1; i <= 114; i++)
        Surah(
          number: i,
          nameSimple: 'S$i',
          nameArabic: 'س',
          translatedName: '',
          versesCount: 3,
          revelationPlace: '',
          bismillahPre: false,
        ),
    ];
  }

  @override
  Future<List<Verse>> verses(int surah) async {
    _check();
    await gate?.future;
    return [
      for (var v = 1; v <= verseCount; v++)
        Verse(
          number: v,
          words: [Word(position: 1, text: 'w')],
        ),
    ];
  }

  @override
  Future<Recitation> recitation(
    int reciterId,
    int surah, {
    bool toPlay = true,
  }) async {
    _check();
    if (surah == missingSurah) throw const ServerFailure(404);
    return Recitation(
      audioUrl: 'rec-$reciterId-$surah',
      evenBitrate: evenBitrate,
      sync: untimed ? SyncQuality.none : SyncQuality.words,
      timings: [
        for (var v = 1; v <= (untimed ? 0 : verseCount); v++)
          VerseTiming(
            verseNumber: v,
            fromMs: (v - 1) * 1000,
            toMs: v * 1000,
            segments: [WordSegment(1, (v - 1) * 1000, v * 1000)],
          ),
      ],
    );
  }

  @override
  List<Reciter> reciters() => const [];

  @override
  List<TranslationSource> translationSources() => const [
    TranslationSource(id: 1, name: 'T', language: 'English'),
  ];

  @override
  Future<Map<int, String>> translation(int source, int surah) async {
    if (surah != 2) await translationGate?.future;
    return {1: 'meaning $surah:1'};
  }
}

/// Plays and pauses as told, and says so, like the real one.
class _Engine implements AudioEngine {
  final _pos = StreamController<Duration>.broadcast(sync: true);
  final _playing = StreamController<bool>.broadcast(sync: true);
  final _duration = StreamController<Duration>.broadcast(sync: true);
  final _completed = StreamController<bool>.broadcast(sync: true);
  final _errors = StreamController<String>.broadcast(sync: true);
  (String, int, bool)? opened;
  bool? even;
  final seeks = <int>[];
  Completer<void>? openGate;
  bool playing_ = false;
  Duration _now = Duration.zero;

  void at(int ms) => _now = Duration(milliseconds: ms);
  void emitPosition(int ms) {
    at(ms);
    _pos.add(_now);
  }

  void emitDuration(int ms) => _duration.add(Duration(milliseconds: ms));
  void emitCompleted() => _completed.add(true);
  void emitError(String m) => _errors.add(m);
  void emitPlaying(bool p) {
    playing_ = p;
    _playing.add(p);
  }

  @override
  Stream<Duration> get position => _pos.stream;
  @override
  Stream<bool> get playing => _playing.stream;
  @override
  Stream<bool> get buffering => const Stream.empty();
  @override
  Stream<bool> get completed => _completed.stream;
  @override
  Stream<Duration> get duration => _duration.stream;
  @override
  Stream<String> get errors => _errors.stream;
  @override
  Duration get currentPosition => _now;
  @override
  bool get isPlaying => playing_;

  @override
  Future<void> open(
    String url, {
    Duration start = Duration.zero,
    bool play = false,
    bool evenBitrate = false,
  }) async {
    opened = (url, start.inMilliseconds, play);
    even = evenBitrate;
    _now = start;
    await openGate?.future;
    emitPlaying(play);
  }

  @override
  Future<void> seek(Duration to) async {
    seeks.add(to.inMilliseconds);
    _now = to;
  }

  @override
  Future<void> play() async => emitPlaying(true);
  @override
  Future<void> pause() async {
    await null; // not from inside the event that asked for it
    emitPlaying(false);
  }

  @override
  Future<void> setVolume(double volume) async {}
  @override
  Future<void> setRate(double rate) async {}
  @override
  Future<void> dispose() async {}
}
