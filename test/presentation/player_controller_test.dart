import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tilawa/core/errors/failure.dart';
import 'package:tilawa/core/platform/audio_engine.dart';
import 'package:tilawa/domain/entities/app_settings.dart';
import 'package:tilawa/domain/entities/quran.dart';
import 'package:tilawa/domain/entities/recitation.dart';
import 'package:tilawa/domain/repositories/repositories.dart';
import 'package:tilawa/domain/rules/hifz.dart';
import 'package:tilawa/presentation/player/providers/player_controller.dart';
import 'package:tilawa/presentation/player/providers/sleep_controller.dart';
import 'package:tilawa/presentation/player/providers/player_state.dart';
import 'package:tilawa/presentation/player/widgets/translation_line.dart';
import 'package:tilawa/presentation/providers/app_providers.dart';

void main() {
  late _FakeEngine engine;
  late _FakeRepo repo;

  ProviderContainer make(AppSettings s) {
    final c = ProviderContainer(
      overrides: [
        audioEngineProvider.overrideWithValue(engine),
        quranRepositoryProvider.overrideWithValue(repo),
        settingsRepositoryProvider.overrideWithValue(_MemSettings(s)),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  setUp(() {
    engine = _FakeEngine();
    repo = _FakeRepo();
  });

  test('cold start resumes at the saved verse, paused', () async {
    final c = make(const AppSettings(surah: 2, verse: 3));
    c.read(playerProvider);
    await settle();
    expect(engine.opened, ('rec-7-2', 2000, false));
    expect(c.read(playerProvider).verseNumber, 3);
  });

  test('the player learns whether it may calculate places', () async {
    final c = make(const AppSettings(surah: 2, verse: 3));
    c.read(playerProvider);
    await settle();
    expect(engine.even, isFalse);
    repo.even = true;
    // Verse timed: its timeline is rebuilt on the way.
    await c.read(playerProvider.notifier).selectReciter(159);
    expect(engine.opened, ('rec-159-2', 2000, true));
    expect(engine.even, isTrue);
  });

  test('repeat-verse loops back to the start of the verse', () async {
    final c = make(
      const AppSettings(surah: 2, verse: 2, repeat: LoopMode.verse),
    );
    c.read(playerProvider);
    await settle();
    engine.emitPosition(1500); // inside verse 2 (1000–2000)
    engine.emitPosition(1990); // about to leave it
    await settle();
    expect(engine.seeks.last, 1000);
  });

  test('changing reciter keeps the verse', () async {
    final c = make(const AppSettings(surah: 2, verse: 1));
    c.read(playerProvider);
    await settle();
    engine.emitPosition(2500); // verse 3
    await c.read(playerProvider.notifier).selectReciter(9);
    expect(engine.opened, ('rec-9-2', 2000, true));
  });

  test('timings that do not fit the audio → audio only, no guessing', () async {
    // The fake's timings cover 3 s; say the audio is 60 s (Maher 67 case).
    // The fake has no envelope, so analysis fails → manual follow.
    final c = make(const AppSettings(surah: 2, verse: 1));
    c.read(playerProvider);
    await settle();
    engine.emitDuration(60000);
    await Future<void>.delayed(const Duration(milliseconds: 1300));
    for (var i = 0; i < 10; i++) {
      await settle(); // references, envelope (fails), verdict
    }
    expect(c.read(playerProvider).recitation!.sync, SyncQuality.none);

    // Position no longer moves the verse; next verse moves only the text.
    engine.emitPosition(40000);
    expect(c.read(playerProvider).verseIndex, 0);
    final seeksBefore = engine.seeks.length;
    await c.read(playerProvider.notifier).nextVerse();
    expect(c.read(playerProvider).verseIndex, 1);
    expect(engine.seeks.length, seeksBefore);
  });

  test('a verse-timed reciter follows the audio by itself', () async {
    final c = make(const AppSettings(surah: 2, verse: 1, reciterId: 159));
    c.read(playerProvider);
    await settle();
    await settle();
    final p = c.read(playerProvider);
    expect(p.ready, isTrue);
    expect(p.recitation!.sync, SyncQuality.verses);
    expect(p.recitation!.timings.first.segments, isNotEmpty); // words placed
    engine.emitDuration(3000); // matches its timings
    await Future<void>.delayed(const Duration(milliseconds: 1300));
    expect(c.read(playerProvider).followingManually, isFalse);
    engine.emitPosition(1500);
    expect(c.read(playerProvider).verseIndex, 1);
    engine.emitPosition(2500);
    expect(c.read(playerProvider).verseIndex, 2);
  });

  test('landing mid-surah without usable timings → audio only', () async {
    // Timings that don't fit (60 s of audio) behave like an untimed one.
    final c = make(const AppSettings(surah: 2, verse: 3));
    c.read(playerProvider);
    await settle();
    engine.emitDuration(60000);
    await Future<void>.delayed(const Duration(milliseconds: 1300));
    for (var i = 0; i < 5; i++) {
      await settle();
    }
    expect(c.read(playerProvider).recitation!.sync, SyncQuality.none);
  });

  test('audio only on one reciter does not leak into the next', () async {
    final c = make(const AppSettings(surah: 2, verse: 3, reciterId: 134));
    c.read(playerProvider);
    await settle();
    engine.emitDuration(60000);
    await Future<void>.delayed(const Duration(milliseconds: 1300));
    for (var i = 0; i < 5; i++) {
      await settle();
    }
    expect(c.read(playerProvider).recitation!.sync, SyncQuality.none);

    // Switch to a word-timed reciter mid-surah.
    await c.read(playerProvider.notifier).selectReciter(7);
    for (var i = 0; i < 5; i++) {
      await settle();
    }
    engine.emitDuration(3000);
    await Future<void>.delayed(const Duration(milliseconds: 1300));
    for (var i = 0; i < 5; i++) {
      await settle();
    }
    final p = c.read(playerProvider);
    expect(p.recitation!.sync, SyncQuality.words);
    expect(p.followingManually, isFalse);
    engine.emitPosition(2500);
    expect(c.read(playerProvider).verseIndex, 2);
    engine.emitPosition(500);
    expect(c.read(playerProvider).verseIndex, 0);
  });

  group('hifz', () {
    Future<ProviderContainer> ready() async {
      final c = make(const AppSettings(surah: 2, verse: 1));
      c.read(playerProvider);
      await settle();
      engine.emitDuration(3000);
      await Future<void>.delayed(const Duration(milliseconds: 1300));
      return c;
    }

    Future<void> hold() =>
        Future<void>.delayed(const Duration(milliseconds: 650));

    test('repeats each verse, moves through the range, then stops', () async {
      final c = await ready();
      final player = c.read(playerProvider.notifier);
      await player.startHifz(
        const HifzPlan(surah: 2, fromVerse: 1, toVerse: 2, verseRepeats: 2),
      );
      expect(engine.seeks.last, 0);
      await hold();

      engine.emitPosition(970); // end of verse 1, first hearing
      expect(engine.seeks.last, 0); // heard again
      expect(c.read(playerProvider).hifzAt!.hearing, 2);
      await hold();

      final seeks = engine.seeks.length;
      engine.emitPosition(970); // second hearing done → verse 2 follows on
      expect(engine.seeks.length, seeks); // no jump needed
      expect(c.read(playerProvider).hifzAt!.verse, 2);
      await hold();

      engine.emitPosition(1970);
      expect(engine.seeks.last, 1000); // verse 2 again
      await hold();

      engine.emitPosition(1970); // range done
      expect(c.read(playerProvider).hifz, isNull);
      expect(engine.pauses, greaterThan(0));
    });

    test('a silence before the next verse is not going back', () async {
      repo.silence = 2200; // verse 1: 0-1000, verse 2: 3200-4200
      final c = make(const AppSettings(surah: 2, verse: 1));
      c.read(playerProvider);
      await settle();
      await c
          .read(playerProvider.notifier)
          .startHifz(
            const HifzPlan(surah: 2, fromVerse: 1, toVerse: 2, verseRepeats: 1),
          );
      await hold();
      engine.emitPosition(970); // heard; verse 2 follows on
      await hold();
      final seeks = engine.seeks.length;
      engine.emitPosition(1800); // still silent
      expect(c.read(playerProvider).hifzAt!.verse, 2);
      engine.emitPosition(100); // this is going back
      expect(c.read(playerProvider).hifzAt!.verse, 1);
      expect(engine.seeks.length, seeks);
    });

    test('repeat-verse chosen while practising stays where it stops', () async {
      final c = await ready();
      final player = c.read(playerProvider.notifier);
      await player.startHifz(
        const HifzPlan(surah: 2, fromVerse: 1, toVerse: 3, verseRepeats: 1),
      );
      player.setRepeat(LoopMode.verse); // on verse 1
      await hold();
      engine.emitPosition(970);
      await hold();
      engine.emitPosition(1970);
      await hold();
      engine.emitPosition(2500);
      final seeks = engine.seeks.length;
      player.stopHifz();
      engine.emitPosition(2600); // verse 3 goes on
      expect(c.read(playerProvider).verseNumber, 3);
      expect(engine.seeks.length, seeks);
    });

    test("pauses for the listener's turn, then carries on", () async {
      final c = await ready();
      final player = c.read(playerProvider.notifier);
      await player.startHifz(
        const HifzPlan(
          surah: 2,
          fromVerse: 1,
          toVerse: 1,
          verseRepeats: 2,
          gap: HifzGap.short,
        ),
      );
      await hold();
      final pauses = engine.pauses;
      engine.emitPosition(970);
      expect(c.read(playerProvider).hifzWaiting, isTrue);
      expect(engine.pauses, pauses + 1);
    });

    test('leaving the range stops the practice', () async {
      final c = await ready();
      await c
          .read(playerProvider.notifier)
          .startHifz(const HifzPlan(surah: 2, fromVerse: 1, toVerse: 1));
      await hold();
      engine.emitPosition(2800); // playback somehow ended up in verse 3
      expect(c.read(playerProvider).hifz, isNull);
    });

    test('next / previous verse inside the range moves the practice', () async {
      final c = await ready();
      final player = c.read(playerProvider.notifier);
      await player.startHifz(
        const HifzPlan(surah: 2, fromVerse: 1, toVerse: 2, verseRepeats: 3),
      );
      await player.nextVerse();
      expect(c.read(playerProvider).hifzAt!.verse, 2);
      expect(c.read(playerProvider).hifzAt!.hearing, 1);
      await player.nextVerse(); // verse 3 is outside the range
      expect(c.read(playerProvider).hifz, isNull);
    });

    test('repeat-verse steps aside while memorising', () async {
      final c = make(
        const AppSettings(surah: 2, verse: 1, repeat: LoopMode.verse),
      );
      c.read(playerProvider);
      await settle();
      engine.emitDuration(3000);
      await Future<void>.delayed(const Duration(milliseconds: 1300));
      await c
          .read(playerProvider.notifier)
          .startHifz(
            const HifzPlan(surah: 2, fromVerse: 1, toVerse: 2, verseRepeats: 1),
          );
      await hold();
      engine.emitPosition(500); // inside verse 1 (pins the verse loop there)
      engine.emitPosition(970); // verse 1 heard once → verse 2 follows on
      await hold();
      final seeks = engine.seeks.length;
      engine.emitPosition(1100); // inside verse 2: the verse loop must not
      engine.emitPosition(1500); // pull playback back to verse 1
      expect(engine.seeks.length, seeks);
      expect(c.read(playerProvider).hifzAt!.verse, 2);
    });

    test('audio-only recordings cannot be practised', () async {
      final c = make(const AppSettings(surah: 2, reciterId: 134));
      c.read(playerProvider);
      await settle();
      final player = c.read(playerProvider.notifier);
      expect(c.read(playerProvider).canPractise, isFalse);
      await player.startHifz(
        const HifzPlan(surah: 2, fromVerse: 1, toVerse: 2),
      );
      expect(c.read(playerProvider).hifz, isNull);
    });
  });

  test('after a reciter change the words wait for the new audio', () async {
    final c = make(const AppSettings(surah: 2, verse: 1));
    c.read(playerProvider);
    await settle();
    engine.emitPosition(2500); // playing verse 3 of the first reciter
    final player = c.read(playerProvider.notifier);
    expect(c.read(playerProvider).verseIndex, 2);

    final switching = player.selectReciter(9);
    // The old sound stops and the word clock freezes at once.
    expect(engine.pauses, greaterThan(0));
    expect(player.clock.running, isFalse);
    await switching;
    expect(engine.opened, ('rec-9-2', 2000, true));

    // The player says "playing" while it is still downloading: still wait.
    engine.emitPlaying(true);
    expect(player.clock.running, isFalse);
    engine.emitPosition(2000); // at the requested start, not moving yet
    expect(player.clock.running, isFalse);
    expect(player.clock.ms, 2000);

    engine.emitPosition(2150); // sound is flowing
    expect(player.clock.running, isTrue);
    expect(player.clock.ms, greaterThanOrEqualTo(2150));
  });

  test('pressing play shows busy until the sound actually flows', () async {
    final c = make(const AppSettings(surah: 2, verse: 2));
    c.read(playerProvider);
    await settle();
    bool busy() => c.read(playerProvider).busy;
    expect(busy(), isFalse, reason: 'loaded and paused: nothing to wait on');

    engine.emitPlaying(true); // "playing" while it is still downloading
    expect(busy(), isTrue);
    engine.emitPlaying(false); // paused while waiting: not waiting any more
    expect(busy(), isFalse);
    engine.emitPlaying(true);
    engine.emitPosition(1000); // at the requested start, not moving yet
    expect(busy(), isTrue);
    engine.emitPosition(1150); // sound is flowing
    expect(busy(), isFalse);
  });

  test(
    'a recording that fails to load shows a problem, not a spinner',
    () async {
      final c = make(const AppSettings(surah: 2, verse: 1));
      c.read(playerProvider);
      await settle();
      engine.playingNow = false;
      engine.emitError('Failed to open https://example/067.mp3');
      expect(c.read(playerProvider).problem, PlayerProblem.server);
      expect(c.read(playerProvider).loading, isFalse);
    },
  );

  test('a stream lost while paused reopens on play, no problem', () async {
    final c = make(const AppSettings(surah: 2, verse: 2));
    c.read(playerProvider);
    await settle();
    engine.emitDuration(60000); // the recording opened
    engine.playingNow = false;
    // The server dropping the idle connection while paused.
    engine.emitError('tcp: ffurl_read returned 0xffffff99');
    expect(c.read(playerProvider).problem, isNull);

    await c.read(playerProvider.notifier).togglePlay();
    expect(engine.opened, ('rec-7-2', 1000, true), reason: 'same moment');
    engine.emitPlaying(true);
    expect(c.read(playerProvider).busy, isTrue, reason: 'waits for sound');
  });

  test('an error while audio plays on is only logged', () async {
    final c = make(const AppSettings(surah: 2, verse: 1));
    c.read(playerProvider);
    await settle();
    engine.emitPosition(500); // sound flowing
    engine.emitError('a recoverable demuxer warning');
    expect(c.read(playerProvider).problem, isNull);
  });

  test('the clock holds its place when stopped and resumes from it', () {
    final clock = PlaybackClock()..sync(1000);
    clock.running = true;
    clock.running = false;
    final held = clock.ms;
    expect(held, greaterThanOrEqualTo(1000));
    clock.running = true; // no jump forward by the time spent stopped
    expect(clock.ms, lessThan(held + 50));
  });

  test('sleep "end of surah" is used up once', () {
    final c = make(const AppSettings());
    final sleep = c.read(sleepProvider.notifier)..afterSurah();
    expect(sleep.takeSurahEnd(), isTrue);
    expect(sleep.takeSurahEnd(), isFalse);
    expect(c.read(sleepProvider), isNull);
  });

  test('offline later on, once the surah list is known, still reads as '
      'offline', () async {
    final c = make(const AppSettings(surah: 2));
    c.read(playerProvider);
    await settle();
    repo.fail = true; // the next surah's verses and recording both fail
    await c.read(playerProvider.notifier).load(3);
    expect(c.read(playerProvider).problem, PlayerProblem.offline);
  });

  test('repeat-verse on the last verse repeats when the file ends', () async {
    final c = make(
      const AppSettings(surah: 2, verse: 3, repeat: LoopMode.verse),
    );
    c.read(playerProvider);
    await settle();
    engine.seeks.clear();
    engine.emitCompleted(); // ended before the loop check saw the verse end
    await settle();
    expect(engine.seeks, [2000], reason: 'back to the start of verse 3');
    expect(engine.plays, 1);
    expect(engine.opened?.$1, 'rec-7-2', reason: 'no move to surah 3');
  });

  testWidgets("a new recording isn't judged by the last one's length", (
    tester,
  ) async {
    final c = make(const AppSettings(surah: 2));
    c.read(playerProvider);
    await tester.pump();
    // The old recording reports a length its timings don't fit…
    engine.emitDuration(60000);
    // …and before that settles, the listener moves on.
    unawaited(c.read(playerProvider.notifier).load(3));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    engine.emitDuration(3000); // the new recording's own length
    await tester.pump(const Duration(seconds: 2));
    expect(c.read(playerProvider).recitation?.sync, SyncQuality.words);
  });

  testWidgets('the meaning comes back with "Try again"', (tester) async {
    final c = make(const AppSettings(surah: 2, translationId: 20));
    c.read(playerProvider);
    c.listen(surahTranslationProvider, (_, _) {});
    await tester.pump();
    expect(c.read(surahTranslationProvider), {1: 'surah 2'});
    repo.fail = true;
    unawaited(c.read(playerProvider.notifier).load(3));
    await tester.pump(const Duration(minutes: 5)); // the retries give up
    await tester.pump(const Duration(minutes: 5));
    repo.fail = false;
    unawaited(c.read(playerProvider.notifier).retry());
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(c.read(playerProvider).ready, isTrue);
    expect(c.read(surahTranslationProvider), {1: 'surah 3'});
    await tester.pump(const Duration(minutes: 1));
  });

  test('offline surfaces as a problem the stage can word', () async {
    repo.fail = true;
    final c = make(const AppSettings());
    c.read(playerProvider);
    await settle();
    await settle();
    expect(c.read(playerProvider).problem, PlayerProblem.offline);
  });
}

class _MemSettings implements SettingsRepository {
  _MemSettings(this.s);
  AppSettings s;
  @override
  AppSettings load() => s;
  @override
  Future<void> save(AppSettings settings) async => s = settings;
}

class _FakeRepo implements QuranRepository {
  bool fail = false;

  @override
  Future<List<Surah>> chapters() async {
    if (fail) throw const UnreachableFailure();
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
  Future<List<Verse>> verses(int surah) async => fail
      ? throw const UnreachableFailure()
      : [
          for (var v = 1; v <= 3; v++)
            Verse(
              number: v,
              words: [Word(position: 1, text: 'w')],
            ),
        ];

  bool even = false;

  /// Between two verses, in ms.
  int silence = 0;

  @override
  Future<Recitation> recitation(
    int reciterId,
    int surah, {
    bool toPlay = true,
  }) async {
    if (fail) throw const UnreachableFailure();
    // Reciter 134 is untimed (like Fatih Seferagic).
    if (reciterId == 134) {
      return Recitation(
        audioUrl: 'rec-134-$surah',
        timings: const [],
        sync: SyncQuality.none,
      );
    }
    // Reciter 159 is "verse timed": windows but no word segments.
    final verseTimed = reciterId == 159;
    return Recitation(
      audioUrl: 'rec-$reciterId-$surah',
      evenBitrate: even,
      sync: verseTimed ? SyncQuality.verses : SyncQuality.words,
      timings: [
        for (var v = 1; v <= 3; v++)
          if ((v - 1) * (1000 + silence) case final from)
            VerseTiming(
              verseNumber: v,
              fromMs: from,
              toMs: from + 1000,
              segments: verseTimed
                  ? const []
                  : [WordSegment(1, from, from + 1000)],
            ),
      ],
    );
  }

  @override
  List<Reciter> reciters() => const [];

  @override
  List<TranslationSource> translationSources() => const [
    TranslationSource(id: 20, language: 'en', name: 'x'),
  ];

  @override
  Future<Map<int, String>> translation(int source, int surah) async =>
      fail ? throw const UnreachableFailure() : {1: 'surah $surah'};
}

class _FakeEngine implements AudioEngine {
  final _pos = StreamController<Duration>.broadcast(sync: true);
  final _playing = StreamController<bool>.broadcast(sync: true);
  final _duration = StreamController<Duration>.broadcast(sync: true);

  void emitDuration(int ms) => _duration.add(Duration(milliseconds: ms));
  (String, int, bool)? opened;
  bool? even;
  final seeks = <int>[];
  Duration _now = Duration.zero;

  void emitPosition(int ms) {
    _now = Duration(milliseconds: ms);
    _pos.add(_now);
  }

  @override
  Stream<Duration> get position => _pos.stream;
  @override
  Stream<bool> get playing => _playing.stream;
  @override
  Stream<bool> get buffering => const Stream.empty();
  final _completed = StreamController<bool>.broadcast(sync: true);
  void emitCompleted() => _completed.add(true);

  @override
  Stream<bool> get completed => _completed.stream;
  @override
  Stream<Duration> get duration => _duration.stream;
  final _errors = StreamController<String>.broadcast(sync: true);
  void emitError(String message) => _errors.add(message);

  @override
  Stream<String> get errors => _errors.stream;
  @override
  Duration get currentPosition => _now;

  /// Whether the fake is "playing"; true so position reports count as
  /// sound flowing unless a test says otherwise.
  bool playingNow = true;
  void emitPlaying(bool p) {
    playingNow = p;
    _playing.add(p);
  }

  @override
  bool get isPlaying => playingNow;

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
  }

  @override
  Future<void> seek(Duration to) async {
    seeks.add(to.inMilliseconds);
    _now = to;
  }

  int plays = 0, pauses = 0;

  @override
  Future<void> play() async => plays++;
  @override
  Future<void> pause() async => pauses++;
  @override
  Future<void> setVolume(double volume) async {}
  @override
  Future<void> setRate(double rate) async {}
  @override
  Future<void> dispose() async {}
}
