import 'dart:async';
import 'dart:async' as async show AsyncError;
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tilawa/core/errors/failure.dart';
import 'package:tilawa/core/platform/audio_engine.dart';
import 'package:tilawa/domain/entities/app_settings.dart';
import 'package:tilawa/domain/entities/quran.dart';
import 'package:tilawa/domain/entities/recitation.dart';
import 'package:tilawa/domain/repositories/repositories.dart';
import 'package:tilawa/domain/rules/arabic_text.dart';
import 'package:tilawa/domain/rules/basmala.dart';
import 'package:tilawa/domain/rules/hifz.dart';
import 'package:tilawa/domain/rules/timeline.dart';
import 'package:tilawa/domain/rules/timing_estimates.dart';
import 'package:tilawa/domain/rules/word_pacing.dart';
import 'package:tilawa/presentation/player/providers/player_state.dart';
import 'package:tilawa/presentation/player/providers/reference_guide.dart';
import 'package:tilawa/presentation/player/providers/sleep_controller.dart';
import 'package:tilawa/presentation/providers/app_providers.dart';
import 'package:tilawa/presentation/settings/providers/settings_controller.dart';

part 'player_hifz.dart';

final playerProvider = NotifierProvider<PlayerController, PlayerState>(
  PlayerController.new,
);

class PlayerController extends Notifier<PlayerState> with _HifzPractice {
  final clock = PlaybackClock();
  final _subs = <StreamSubscription<Object?>>[];
  int _loadGen = 0;
  bool _advancing = false;

  /// The verse being looped while repeat-verse is on; pinned so crossing
  /// into the next verse for a few ms doesn't move the loop.
  @override
  int? _loopIndex;

  /// The current load's verses and requested start, kept until the audio's
  /// length is known (needed to check or rebuild the timeline).
  ({int gen, List<Verse> verses, int startVerse, bool play})? _pending;

  Timer? _durationSettle;
  static const _settleTime = Duration(milliseconds: 1200);

  /// The next surah has been warmed up for a seamless auto-advance.
  int? _prefetched;

  /// From asking for a new recording until its sound actually flows, the
  /// clock (and so the lit word) waits at [_holdFrom]. "Playing" alone
  /// isn't proof: the player says so while it is still downloading.
  bool _holding = false;
  int _holdFrom = 0;

  /// The current recording has opened (its length is known).
  bool _opened = false;

  /// The stream broke while paused: a server dropping an idle connection,
  /// not a recording that failed. Playing again reopens it where it was.
  bool _reopen = false;

  /// Holds (or releases) the clock for a new recording, and lets the UI
  /// show that the listener is waiting for sound.
  set _hold(bool v) {
    _holding = v;
    if (state.waitingForSound != v) {
      state = state.copyWith(waitingForSound: v);
    }
  }

  @override
  AudioEngine get _engine => ref.read(audioEngineProvider);
  QuranRepository get _repo => ref.read(quranRepositoryProvider);
  @override
  SettingsController get _settings => ref.read(settingsProvider.notifier);
  AppSettings get _s => ref.read(settingsProvider);

  @override
  PlayerState build() {
    final s = ref.read(settingsProvider);
    final e = _engine;
    clock.rate = s.rate;
    _subs.addAll([
      e.position.listen((p) => _onPosition(p.inMilliseconds)),
      e.playing.listen((p) {
        if (!_holding) {
          clock
            ..sync(e.currentPosition.inMilliseconds)
            ..running = p;
        }
        // Pressing play during the listener's turn ends the turn.
        if (p && state.hifzWaiting) {
          _hifzTurn?.cancel();
          state = state.copyWith(hifzWaiting: false);
        }
        state = state.copyWith(playing: p);
      }),
      e.buffering.listen((b) {
        // Freeze the extrapolation while the network catches up.
        if (!_holding) {
          clock
            ..sync(e.currentPosition.inMilliseconds)
            ..running = !b && e.isPlaying;
        }
        state = state.copyWith(buffering: b);
      }),
      e.duration.listen((d) {
        if (d > Duration.zero) _opened = true;
        state = state.copyWith(duration: d);
        // The first length the player reports can be a bitrate estimate it
        // corrects a moment later; judge the timeline on the settled one.
        // Not while a new surah loads: this length is still the old one's.
        _durationSettle?.cancel();
        if (state.loading) return;
        _durationSettle = Timer(
          _settleTime,
          () => _onDuration(state.duration.inMilliseconds),
        );
      }),
      e.errors.listen(_onAudioError),
      e.completed.listen((c) {
        if (c) _onCompleted();
      }),
    ]);
    ref.onDispose(() {
      _durationSettle?.cancel();
      _hifzTurn?.cancel();
      for (final sub in _subs) {
        sub.cancel();
      }
    });
    unawaited(_start(s));
    return PlayerState(surah: s.surah, reciterId: s.reciterId);
  }

  Future<void> _start(AppSettings s) async {
    await _engine.setVolume(s.volume);
    await _engine.setRate(s.rate);
    await load(s.surah, startVerse: s.verse, autoplay: false);
  }

  // ───────────────────────────── loading ─────────────────────────────

  Future<void> load(
    int surah, {
    int? reciterId,
    int startVerse = 1,
    bool autoplay = true,
  }) async {
    final gen = ++_loadGen;
    // A length still settling belongs to the recording being replaced;
    // judged later, it would be held against the new one.
    _durationSettle?.cancel();
    final rid = reciterId ?? state.reciterId;
    _loopIndex = null;
    // The old recording stops now and the lit word stays where it is, so
    // the text never runs on over silence while the new one downloads.
    _hold = true;
    _holdFrom = clock.ms;
    clock.running = false;
    if (_engine.isPlaying) unawaited(_engine.pause());
    if (state.hifz != null && state.hifz!.surah != surah) stopHifz();
    state = state.copyWith(
      surah: surah,
      reciterId: rid,
      loading: true,
      clearProblem: true,
      verseIndex: startVerse - 1,
    );
    _settings.update(
      (s) => s.copyWith(surah: surah, reciterId: rid, verse: startVerse),
    );
    try {
      // All three at once: on a cold start the surah list no longer
      // delays the surah itself.
      final (chapters, verses, raw) = await (
        state.chapters.isEmpty
            ? _repo.chapters()
            : Future.value(state.chapters),
        _repo.verses(surah),
        _repo.recitation(rid, surah),
      ).wait;
      if (state.chapters.isEmpty) state = state.copyWith(chapters: chapters);
      if (gen != _loadGen) return; // the user already moved on
      final shapes = raw.sync == SyncQuality.verses
          ? await referenceShapesFor(
              _repo,
              verses: verses,
              surah: surah,
              reciterId: rid,
            )
          : const <int, VerseWordShape>{};
      if (gen != _loadGen) return;
      final rec = carveOutBasmala(
        withEstimatedWords(raw, verses, shapes: shapes),
        verses,
        surah: surah,
      );
      _pending = (
        gen: gen,
        verses: verses,
        startVerse: startVerse,
        play: autoplay,
      );
      final idx = _indexOfVerse(rec, startVerse);
      final startMs = idx == 0 ? 0 : rec.timings[idx].fromMs;
      state = state.copyWith(
        verses: verses,
        recitation: rec,
        verseIndex: idx,
        loading: false,
      );
      _advancing = false;
      clock
        ..sync(startMs)
        ..running = false;
      _holdFrom = startMs;
      _opened = false;
      _reopen = false;
      await _engine.open(
        rec.audioUrl,
        start: Duration(milliseconds: startMs),
        // Untimed and resuming mid-surah: start once the rough position of
        // that verse is known (needs the audio's length).
        play: autoplay && (rec.timings.isNotEmpty || startVerse <= 1),
      );
    } catch (e) {
      if (gen != _loadGen) return;
      state = state.copyWith(
        loading: false,
        problem: switch (_cause(e)) {
          UnreachableFailure() => PlayerProblem.offline,
          ServerFailure(status: 404) => PlayerProblem.missing,
          _ => PlayerProblem.server,
        },
      );
    }
  }

  /// What made a load fail. `.wait` on a record of futures throws a
  /// ParallelWaitError whose errors are wrapped in dart:async's AsyncError,
  /// so matching it straight against the failures never hit: offline read
  /// as a server problem whenever the surah list was already known.
  /// (Prefixed: flutter_riverpod exports an AsyncError of its own, which
  /// silently wins over dart:async's.)
  static Object _cause(Object e) => switch (e) {
    ParallelWaitError(
      errors: (
        final async.AsyncError? a,
        final async.AsyncError? b,
        final async.AsyncError? c,
      ),
    ) =>
      (a ?? b ?? c)?.error ?? e,
    ParallelWaitError(
      errors: (final async.AsyncError? a, final async.AsyncError? b),
    ) =>
      (a ?? b)?.error ?? e,
    _ => e,
  };

  /// The audio's length is known: check the timeline fits this recording.
  /// No timings, or timings made for a different edit of the audio (Maher
  /// 67 once: 325 s of timings, 507 s of audio), means audio only.
  void _onDuration(int durationMs) {
    final w = _pending;
    final rec = state.recitation;
    if (w == null || w.gen != _loadGen || durationMs <= 0 || rec == null) {
      return;
    }
    _pending = null;
    // Recordings often run on past the last verse (silence, a closing
    // phrase), so only a gross mismatch counts: off by more than 10% and
    // 15 s.
    final fits =
        rec.timings.isNotEmpty &&
        (rec.timings.last.toMs - durationMs).abs() <=
            math.max(15000, durationMs * 0.10);
    if (kDebugMode) {
      debugPrint(
        '[sync] reciter ${state.reciterId}, surah ${state.surah}: '
        '${rec.timings.isEmpty ? 'no timings' : 'timings ${(rec.timings.last.toMs / 1000).round()}s'}'
        ' vs audio ${(durationMs / 1000).round()}s → '
        '${fits ? 'synced' : 'audio only'}',
      );
    }
    if (fits) return;
    // A rough, text-based layout: only for landing near a chosen verse
    // and for counting verses. Nothing is highlighted from it.
    final rough = estimateVerseTimings(
      rec,
      w.verses,
      durationMs,
      hasBasmala: opensWithBasmala(state.surah),
    );
    final idx = _indexOfVerse(rough, w.startVerse);
    state = state.copyWith(
      recitation: Recitation(
        audioUrl: rec.audioUrl,
        timings: rough.timings,
        sync: SyncQuality.none,
      ),
      verseIndex: idx,
    );
    if (idx > 0 && clock.ms < 1500) {
      unawaited(
        _seekMs(rough.timings[idx].fromMs).then((_) {
          if (w.play && w.gen == _loadGen) _play();
        }),
      );
    }
  }

  /// The recording couldn't be opened or stopped streaming. While it plays
  /// on, the player recovered by itself: only log it. Otherwise show the
  /// problem with a retry.
  void _onAudioError(String message) {
    if (kDebugMode) debugPrint('[audio] $message');
    if (_engine.isPlaying && !_holding) return;
    // Paused on a recording that had opened: the server let the idle
    // stream go. Not worth an error screen; play reopens it.
    if (!_engine.isPlaying && _opened && !state.loading) {
      _reopen = true;
      return;
    }
    _hold = false;
    clock.running = false;
    state = state.copyWith(
      loading: false,
      playing: false,
      problem: PlayerProblem.server,
    );
  }

  /// Audio only: the text, when shown, moves with the listener (← →).
  @override
  bool get _following => state.followingManually;

  int _indexOfVerse(Recitation rec, int verse) {
    final i = rec.timings.indexWhere((t) => t.verseNumber == verse);
    return i < 0 ? 0 : i;
  }

  void retry() => load(state.surah, startVerse: state.verseNumber);

  // ───────────────────────────── playback ────────────────────────────

  void _onPosition(int ms) {
    if (_holding) {
      // Waiting for the new recording: it has started once the position
      // moves on from where it was asked to begin, while playing.
      if (!_engine.isPlaying || ms <= _holdFrom + 30) return;
      _hold = false;
      clock.running = !state.buffering;
    }
    clock.sync(ms);
    final timings = state.recitation?.timings;
    if (timings == null || timings.isEmpty || state.loading) return;
    if (_following) {
      if (state.hifz != null) stopHifz(); // needs verse timings
      return;
    }
    if (state.hifz != null && _hifzTick(ms, timings)) return;

    // Memorising has its own repeats; the verse loop steps aside.
    if (_s.repeat == LoopMode.verse && state.hifz == null) {
      final loop = _loopIndex ??= state.verseIndex;
      final t = timings[loop];
      if (ms >= t.toMs - 40 || ms < t.fromMs - 500) {
        _seekMs(t.fromMs);
        return;
      }
    }

    final idx = verseIndexAt(timings, ms);
    if (idx >= timings.length - 2) _prefetchNext();
    if (idx != state.verseIndex) {
      state = state.copyWith(verseIndex: idx);
      _settings.update((s) => s.copyWith(verse: timings[idx].verseNumber));
    }
  }

  void _prefetchNext() {
    final next = state.surah + 1;
    if (next > 114 || _prefetched == next || !_s.autoAdvance) return;
    _prefetched = next;
    // Cached by the repository; failures just mean a normal load later.
    _repo.verses(next).ignore();
    _repo.recitation(state.reciterId, next).ignore();
  }

  Future<void> _onCompleted() async {
    if (_advancing) return;
    final timings = state.recitation?.timings;
    if (state.hifz != null && timings != null && timings.isNotEmpty) {
      _hifzTick(timings.last.toMs, timings, ended: true);
      return;
    }
    // Repeating a verse: the file can end before the position check sees
    // the verse's end (a last verse's timing often runs to the very end).
    // The verse wins, as it does mid-surah.
    if (_s.repeat == LoopMode.verse &&
        !_following &&
        timings != null &&
        timings.isNotEmpty) {
      final loop = (_loopIndex ?? state.verseIndex).clamp(
        0,
        timings.length - 1,
      );
      _loopIndex = loop;
      await _seekMs(timings[loop].fromMs);
      await _play();
      return;
    }
    if (ref.read(sleepProvider.notifier).takeSurahEnd()) return;
    if (_s.repeat == LoopMode.surah) {
      await _seekMs(0);
      await _play();
    } else if (_s.autoAdvance && state.surah < 114) {
      _advancing = true;
      await load(state.surah + 1);
    }
  }

  @override
  Future<void> _seekMs(int ms) async {
    if (_holding) _holdFrom = ms;
    clock.sync(ms);
    await _engine.seek(Duration(milliseconds: ms));
  }

  Future<void> togglePlay() async {
    if (state.problem != null && !state.ready) return retry();
    if (!state.ready) return;
    if (_reopen && !state.playing) return _play();
    await _engine.playOrPause();
  }

  /// Plays on; after a stream lost while paused, from a fresh one at the
  /// same moment, the lit word waiting for the sound.
  @override
  Future<void> _play() async {
    final rec = state.recitation;
    if (!_reopen || rec == null) return _engine.play();
    _reopen = false;
    _opened = false;
    _hold = true;
    _holdFrom = clock.ms;
    await _engine.open(
      rec.audioUrl,
      start: Duration(milliseconds: clock.ms),
      play: true,
    );
  }

  Future<void> seekToVerse(int index, {bool play = false}) async {
    final timings = state.recitation?.timings;
    if (timings == null || timings.isEmpty) return;
    final i = index.clamp(0, timings.length - 1);
    if (_following) {
      // We don't know where this verse is in the audio: move the text only.
      state = state.copyWith(verseIndex: i);
      _settings.update((s) => s.copyWith(verse: timings[i].verseNumber));
      if (play && !state.playing) await _play();
      return;
    }
    if (_loopIndex != null) _loopIndex = i;
    _hifzFollow(timings[i].verseNumber);
    state = state.copyWith(verseIndex: i);
    await _seekMs(timings[i].fromMs);
    if (play && !state.playing) await _play();
  }

  /// Jump to the moment a word is first spoken (click a word to hear it).
  Future<void> seekToWord(int verseIndex, int position) async {
    final timings = state.recitation?.timings;
    if (timings == null || verseIndex >= timings.length || _following) return;
    final t = timings[verseIndex];
    final seg = t.segments.where((s) => s.position == position).firstOrNull;
    if (_loopIndex != null) _loopIndex = verseIndex;
    _hifzFollow(t.verseNumber);
    await _seekMs(seg?.startMs ?? t.fromMs);
    if (!state.playing) await _play();
  }

  Future<void> seekFraction(double f) async {
    final total = state.duration.inMilliseconds;
    final timings = state.recitation?.timings;
    if (total <= 0 || timings == null || timings.isEmpty) return;
    final ms = (total * f.clamp(0.0, 1.0)).round();
    if (_loopIndex != null) _loopIndex = verseIndexAt(timings, ms);
    _hifzFollow(timings[verseIndexAt(timings, ms)].verseNumber);
    await _seekMs(ms);
  }

  Future<void> nextVerse() async {
    final timings = state.recitation?.timings;
    if (timings == null) return;
    if (state.verseIndex >= timings.length - 1) return nextSurah();
    await seekToVerse(state.verseIndex + 1);
  }

  Future<void> prevVerse() async {
    final timings = state.recitation?.timings;
    if (timings == null || timings.isEmpty) return;
    if (_following) {
      if (state.verseIndex > 0) await seekToVerse(state.verseIndex - 1);
      return;
    }
    final target = previousVerseTarget(timings, state.verseIndex, clock.ms);
    final atVeryStart =
        target == 0 &&
        state.verseIndex == 0 &&
        clock.ms - timings.first.fromMs <= restartThresholdMs;
    if (atVeryStart && state.surah > 1) {
      final prev = state.surah - 1;
      final last = state.chapters.length >= prev
          ? state.chapters[prev - 1].versesCount
          : 1;
      return load(prev, startVerse: last, autoplay: state.playing);
    }
    await seekToVerse(target);
  }

  Future<void> nextSurah() async {
    if (state.surah < 114) await load(state.surah + 1);
  }

  Future<void> prevSurah() async {
    if (state.surah > 1) await load(state.surah - 1);
  }

  Future<void> selectSurah(int surah) => load(surah);

  /// Go to [surah]:[verse] and play from there.
  Future<void> jumpTo(int surah, int verse) async {
    if (surah == state.surah && state.ready) {
      final timings = state.recitation!.timings;
      final i = timings.indexWhere((t) => t.verseNumber == verse);
      if (i >= 0 && _following) {
        // Audio only: a chosen verse also moves the audio, roughly there.
        await _seekMs(timings[i].fromMs);
      }
      if (i >= 0) return seekToVerse(i, play: true);
    }
    await load(surah, startVerse: verse);
  }

  /// Changing voice keeps your place: playback resumes at the same verse.
  Future<void> selectReciter(int id) async {
    if (id == state.reciterId) return;
    await load(state.surah, reciterId: id, startVerse: state.verseNumber);
  }

  List<Reciter> get reciters => _repo.reciters();

  // ───────────────────────────── options ─────────────────────────────

  void cycleRepeat() => setRepeat(
    LoopMode.values[(_s.repeat.index + 1) % LoopMode.values.length],
  );

  void setRepeat(LoopMode m) {
    _loopIndex = m == LoopMode.verse ? state.verseIndex : null;
    _settings.update((s) => s.copyWith(repeat: m));
  }

  Future<void> setVolume(double v) async {
    final vol = v.clamp(0.0, 100.0);
    _settings.update((s) => s.copyWith(volume: vol));
    await _engine.setVolume(vol);
  }

  Future<void> nudgeVolume(double delta) => setVolume(_s.volume + delta);

  Future<void> setRate(double r) async {
    clock
      ..sync(clock.ms)
      ..rate = r;
    _settings.update((s) => s.copyWith(rate: r));
    await _engine.setRate(r);
  }
}
