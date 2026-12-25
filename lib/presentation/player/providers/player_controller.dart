import 'dart:async';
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
import 'package:tilawa/domain/rules/verse_counts.dart';
import 'package:tilawa/domain/rules/word_pacing.dart';
import 'package:tilawa/presentation/player/providers/player_state.dart';
import 'package:tilawa/presentation/player/providers/reference_guide.dart';
import 'package:tilawa/presentation/player/providers/sleep_controller.dart';
import 'package:tilawa/presentation/providers/app_providers.dart';
import 'package:tilawa/presentation/settings/providers/settings_controller.dart';

part 'player_hifz.dart';
part 'player_moves.dart';

final playerProvider = NotifierProvider<PlayerController, PlayerState>(
  PlayerController.new,
);

class PlayerController extends Notifier<PlayerState>
    with _HifzPractice, _Moves {
  @override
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
  ({int gen, List<Verse> verses, int startVerse})? _pending;

  /// Whether the recording being loaded should sound once it's here. Play
  /// and pause pressed meanwhile change this.
  bool get _playWhenLoaded => state.willPlay;
  set _playWhenLoaded(bool on) {
    if (state.willPlay != on) state = state.copyWith(willPlay: on);
  }

  /// A seek asked for before the recording opened: mpv drops those.
  int? _seekWhenOpen;

  Timer? _durationSettle;
  static const _settleTime = Duration(milliseconds: 1200);

  /// The reciter and surah warmed up for a seamless auto-advance.
  (int, int)? _prefetched;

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

  /// An error on a recording that opened but hasn't sounded can be a few
  /// broken frames mpv gets past: it has failed if it's still silent when
  /// this runs out.
  Timer? _silence;
  static const _silenceTime = Duration(seconds: 4);

  /// Where an audio-only recording was lost. No verse tells, so [retry]
  /// goes back by the time.
  ({String url, int ms})? _lost;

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
        // A recording the listener has already moved on from, opened late.
        if (p && !state.ready) {
          unawaited(e.pause());
          return;
        }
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
        if (d > Duration.zero) _onOpened();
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
      _loadGen++; // a load still running has nowhere to report
      _durationSettle?.cancel();
      _silence?.cancel();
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

  @override
  Future<void> load(
    int surah, {
    int? reciterId,
    int startVerse = 1,
    bool autoplay = true,
    bool resume = false,
  }) async {
    final gen = ++_loadGen;
    if (!resume) _lost = null;
    _playWhenLoaded = autoplay;
    _seekWhenOpen = null;
    // A length still settling belongs to the recording being replaced;
    // judged later, it would be held against the new one.
    _durationSettle?.cancel();
    _silence?.cancel();
    final rid = reciterId ?? state.reciterId;
    _loopIndex = null;
    // The old recording stops now, and its text goes with it: kept, a
    // failed load would leave the old surah playable under the new name.
    _hold = true;
    _holdFrom = clock.ms;
    clock.running = false;
    if (_engine.isPlaying) unawaited(_engine.pause());
    if (state.hifz != null && state.hifz!.surah != surah) stopHifz();
    _endTurn();
    state = state.copyWith(
      surah: surah,
      reciterId: rid,
      loading: true,
      clearProblem: true,
      clearRecording: true,
      verseIndex: startVerse - 1,
    );
    _settings.update(
      (s) => s.copyWith(surah: surah, reciterId: rid, verse: startVerse),
    );
    // On its own: a surah that fails to load mustn't take the list of
    // surahs with it, nor the list delay the surah.
    unawaited(ensureChapters());
    try {
      final (verses, raw) = await (
        _repo.verses(surah),
        _repo.recitation(rid, surah),
      ).wait;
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
      _pending = (gen: gen, verses: verses, startVerse: startVerse);
      final idx = _indexOfVerse(rec, startVerse);
      final startMs = _lost?.url == rec.audioUrl
          ? _lost!.ms
          : (idx == 0 ? 0 : rec.timings[idx].fromMs);
      _lost = null;
      state = state.copyWith(
        verses: verses,
        recitation: rec,
        verseIndex: idx,
        loading: false,
        clearProblem: true,
      );
      _advancing = false;
      clock
        ..running = false
        ..jump(startMs);
      _hold = true;
      _holdFrom = startMs;
      _opened = false;
      _reopen = false;
      await _engine.open(
        rec.audioUrl,
        start: Duration(milliseconds: startMs),
        evenBitrate: rec.evenBitrate,
        // Untimed and resuming mid-surah: start once the rough position of
        // that verse is known (needs the audio's length).
        play:
            _playWhenLoaded &&
            (rec.timings.isNotEmpty || startVerse <= 1 || startMs > 0),
      );
    } catch (e) {
      if (gen != _loadGen) return;
      // Nothing to wait for, and the times on the bar were the old surah's.
      _hold = false;
      clock.jump(0);
      state = state.copyWith(
        loading: false,
        duration: Duration.zero,
        problem: switch (causeOf(e)) {
          UnreachableFailure() => PlayerProblem.offline,
          ServerFailure(status: 404) => PlayerProblem.missing,
          _ => PlayerProblem.server,
        },
      );
    }
  }

  Future<void>? _chaptersLoad;

  /// The list of surahs, asked for until it's here: with every load, and
  /// by the surah picker.
  Future<void> ensureChapters() {
    if (state.chapters.isNotEmpty) return Future.value();
    return _chaptersLoad ??= _loadChapters().whenComplete(
      () => _chaptersLoad = null,
    );
  }

  Future<void> _loadChapters() async {
    if (state.chaptersFailed) state = state.copyWith(chaptersFailed: false);
    try {
      final chapters = await _repo.chapters();
      if (ref.mounted) state = state.copyWith(chapters: chapters);
    } catch (_) {
      if (ref.mounted) state = state.copyWith(chaptersFailed: true);
    }
  }

  /// The recording's length is known, so mpv takes seeks now.
  void _onOpened() {
    _opened = true;
    final to = _seekWhenOpen;
    if (to == null || state.loading) return;
    _seekWhenOpen = null;
    if ((_engine.currentPosition.inMilliseconds - to).abs() > 300) {
      unawaited(_engine.seek(Duration(milliseconds: to)));
    }
  }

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
      recitation: rough.copyWith(sync: SyncQuality.none),
      verseIndex: idx,
    );
    if (idx > 0 && clock.ms < 1500) {
      unawaited(
        _seekMs(rough.timings[idx].fromMs).then((_) {
          if (_playWhenLoaded && w.gen == _loadGen) _play();
        }),
      );
    } else if (rec.timings.isEmpty && w.startVerse > 1 && _playWhenLoaded) {
      // Opened paused to land on its verse, and moved elsewhere meanwhile.
      if (!_engine.isPlaying) unawaited(_play());
    }
  }

  /// The recording couldn't be opened or stopped streaming. While it plays
  /// on, the player recovered by itself: only log it. Otherwise show the
  /// problem with a retry.
  void _onAudioError(String message) {
    if (kDebugMode) debugPrint('[audio] $message');
    // While a new one loads, it's the old recording complaining; after a
    // problem, the one let go (mpv says twice that it can't open one).
    if (!state.ready) return;
    if (_engine.isPlaying && !_holding) return;
    // Paused on a recording that had opened: the server let the idle
    // stream go. Not worth an error screen; play reopens it.
    if (!_engine.isPlaying && _opened && !state.loading) {
      _reopen = true;
      return;
    }
    if (!_opened) return _fail(PlayerProblem.server);
    if (_silence?.isActive ?? false) return;
    _silence = Timer(_silenceTime, () {
      if (!_holding) return; // it sounds: mpv got past it
      if (!_engine.isPlaying) {
        _reopen = true;
      } else {
        _fail(PlayerProblem.server);
      }
    });
  }

  /// The recording can't go on. It is let go, so that nothing plays on
  /// behind the message, and Play, a chosen verse and Retry all load it
  /// anew from where it was.
  void _fail(PlayerProblem problem) {
    _hold = false;
    clock.running = false;
    _silence?.cancel();
    unawaited(_engine.pause());
    stopHifz();
    final url = state.recitation?.audioUrl;
    _lost = _following && url != null ? (url: url, ms: clock.ms) : null;
    state = state.copyWith(
      loading: false,
      playing: false,
      problem: problem,
      verseIndex: state.verseNumber - 1,
      clearRecording: true,
    );
  }

  /// Audio only: the text, when shown, moves with the listener (← →).
  @override
  bool get _following => state.followingManually;

  int _indexOfVerse(Recitation rec, int verse) {
    final i = rec.timings.indexWhere((t) => t.verseNumber == verse);
    return i < 0 ? 0 : i;
  }

  Future<void> retry() =>
      load(state.surah, startVerse: state.verseNumber, resume: true);

  // ───────────────────────────── playback ────────────────────────────

  void _onPosition(int ms) {
    if (state.loading) return; // the old recording's
    if (_holding) {
      // Waiting for the new recording: it has started once the position
      // moves on from where it was asked to begin, while playing.
      if (!_engine.isPlaying || ms <= _holdFrom + 30) return;
      _hold = false;
      clock.running = !state.buffering;
    }
    clock.sync(ms);
    final timings = state.recitation?.timings;
    if (timings == null || timings.isEmpty) return;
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
    final next = (state.reciterId, state.surah + 1);
    if (next.$2 > 114 || _prefetched == next || !_s.autoAdvance) return;
    _prefetched = next;
    // Cached by the repository; failures just mean a normal load later.
    _repo.verses(next.$2).ignore();
    _repo.recitation(next.$1, next.$2).ignore();
  }

  /// mpv reports a stream that died as finished. A length can be off (a
  /// bitrate estimate), so this asks for a clear gap: 10 s and, where the
  /// recording is timed, before its last verse; else half of the file.
  bool get _cutShort {
    final total = state.duration.inMilliseconds;
    final at = _engine.currentPosition.inMilliseconds;
    if (total <= 0 || at > total - 10000) return false;
    final timings = state.recitation?.timings;
    return _following || timings == null || timings.isEmpty
        ? at < total * 0.5
        : at < timings.last.fromMs;
  }

  Future<void> _onCompleted() async {
    if (_advancing || !state.ready) return;
    if (_cutShort) return _fail(PlayerProblem.offline);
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
    if (!_opened) _seekWhenOpen = ms;
    clock.jump(ms);
    await _engine.seek(Duration(milliseconds: ms));
  }

  /// Does what the button shows.
  Future<void> togglePlay() => state.showsPlaying ? pause() : play();

  /// Plays, whatever it did before (a toggle can't promise that: the
  /// engine may be about to say it plays already).
  Future<void> play() async {
    if (state.problem != null) return retry();
    _playWhenLoaded = true;
    if (state.ready) await _play();
  }

  /// Stops the sound, and what would start it by itself in a moment: a
  /// surah still loading, or the end of the listener's turn.
  Future<void> pause() async {
    _playWhenLoaded = false;
    _endTurn();
    await _engine.pause();
  }

  /// Plays on; after a stream lost while paused, from a fresh one at the
  /// same moment, the lit word waiting for the sound.
  @override
  Future<void> _play() async {
    final rec = state.recitation;
    if (rec == null) return; // the engine still has the old one
    if (!_reopen) return _engine.play();
    _reopen = false;
    _opened = false;
    _silence?.cancel();
    _seekWhenOpen = null;
    _hold = true;
    _holdFrom = clock.ms;
    await _engine.open(
      rec.audioUrl,
      start: Duration(milliseconds: clock.ms),
      play: true,
      evenBitrate: rec.evenBitrate,
    );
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
