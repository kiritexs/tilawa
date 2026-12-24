import 'package:flutter/foundation.dart';
import 'package:tilawa/domain/entities/quran.dart';
import 'package:tilawa/domain/entities/recitation.dart';
import 'package:tilawa/domain/rules/hifz.dart';

/// Why the player can't show anything. Worded in the widgets.
enum PlayerProblem { offline, missing, server }

class PlayerState {
  const PlayerState({
    this.chapters = const [],
    this.chaptersFailed = false,
    required this.surah,
    required this.reciterId,
    this.verses,
    this.recitation,
    this.loading = true,
    this.problem,
    this.playing = false,
    this.buffering = false,
    this.waitingForSound = false,
    this.willPlay = false,
    this.verseIndex = 0,
    this.duration = Duration.zero,
    this.hifz,
    this.hifzAt,
    this.hifzWaiting = false,
  });

  final List<Surah> chapters;

  /// The surah list couldn't be read; the surah picker offers to try again.
  final bool chaptersFailed;
  final int surah;
  final int reciterId;
  final List<Verse>? verses;
  final Recitation? recitation;
  final bool loading;
  final PlayerProblem? problem;
  final bool playing;
  final bool buffering;

  /// A new recording was asked for and isn't sounding yet. The engine
  /// reports "playing" while it is still downloading, so [playing] alone
  /// doesn't mean the listener hears anything.
  final bool waitingForSound;

  /// The recording being loaded, or opened and not sounding yet, will sound
  /// by itself.
  final bool willPlay;

  /// What the play button shows, and so what pressing it undoes: until the
  /// sound flows, whether it's going to.
  bool get showsPlaying =>
      loading ? willPlay : playing || (waitingForSound && willPlay);

  /// The listener is waiting on something: the surah loading, the network
  /// catching up, or pressed play on a recording that hasn't started.
  bool get busy => loading || buffering || (showsPlaying && waitingForSound);

  /// Index into `recitation.timings` (and `verses`); updated at the player's
  /// position-report rate. Per-frame state comes from the clock instead.
  final int verseIndex;
  final Duration duration;

  /// Memorisation practice in progress, where it is, and whether the
  /// player is paused for the listener to recite.
  final HifzPlan? hifz;
  final HifzProgress? hifzAt;
  final bool hifzWaiting;

  bool get ready => verses != null && recitation != null && !loading;

  /// No synced timeline: audio only. The text, if shown, moves only when
  /// the listener moves it.
  bool get followingManually {
    final r = recitation;
    return r == null || r.timings.isEmpty || r.sync == SyncQuality.none;
  }

  /// Memorising needs a verse timeline (not an audio-only recording).
  bool get canPractise => ready && !followingManually;

  Surah? get surahInfo => chapters.length >= surah ? chapters[surah - 1] : null;

  /// The verse on screen; while a recording loads or after it failed, the
  /// one that was asked for.
  int get verseNumber {
    final t = recitation?.timings;
    if (t == null || t.isEmpty) return verseIndex + 1;
    return t[verseIndex.clamp(0, t.length - 1)].verseNumber;
  }

  PlayerState copyWith({
    List<Surah>? chapters,
    bool? chaptersFailed,
    int? surah,
    int? reciterId,
    List<Verse>? verses,
    Recitation? recitation,
    bool clearRecording = false,
    bool? loading,
    PlayerProblem? problem,
    bool clearProblem = false,
    bool? playing,
    bool? buffering,
    bool? waitingForSound,
    bool? willPlay,
    int? verseIndex,
    Duration? duration,
    HifzPlan? hifz,
    HifzProgress? hifzAt,
    bool? hifzWaiting,
    bool clearHifz = false,
  }) => PlayerState(
    chapters: chapters ?? this.chapters,
    chaptersFailed: chaptersFailed ?? this.chaptersFailed,
    surah: surah ?? this.surah,
    reciterId: reciterId ?? this.reciterId,
    verses: clearRecording ? null : (verses ?? this.verses),
    recitation: clearRecording ? null : (recitation ?? this.recitation),
    loading: loading ?? this.loading,
    problem: clearProblem ? null : (problem ?? this.problem),
    playing: playing ?? this.playing,
    buffering: buffering ?? this.buffering,
    waitingForSound: waitingForSound ?? this.waitingForSound,
    willPlay: willPlay ?? this.willPlay,
    verseIndex: verseIndex ?? this.verseIndex,
    duration: duration ?? this.duration,
    hifz: clearHifz ? null : (hifz ?? this.hifz),
    hifzAt: clearHifz ? null : (hifzAt ?? this.hifzAt),
    hifzWaiting: clearHifz ? false : (hifzWaiting ?? this.hifzWaiting),
  );
}

/// The engine reports position every ~100–200 ms, which would make a word
/// sweep stutter. The clock extrapolates between reports with a stopwatch
/// so every frame gets a smooth position.
class PlaybackClock {
  int _baseMs = 0;
  final _since = Stopwatch();
  bool _running = false;
  double rate = 1;

  /// Ticks when the listener moved ([jump]): with playback paused, nothing
  /// else says that the position changed.
  final moved = ValueNotifier<int>(0);

  bool get running => _running;

  /// Stopping keeps the position reached; starting counts from now. So
  /// pausing or resuming without a [sync] can't make the position jump.
  set running(bool on) {
    if (on == _running) return;
    if (on) {
      _since
        ..reset()
        ..start();
    } else {
      _baseMs = ms;
      _since.stop();
    }
    _running = on;
  }

  void sync(int ms) {
    _baseMs = ms;
    _since
      ..reset()
      ..start();
  }

  /// [sync] to a place the listener chose, and say so.
  void jump(int ms) {
    sync(ms);
    moved.value++;
  }

  int get ms => _running
      ? _baseMs + (_since.elapsedMilliseconds * rate).round()
      : _baseMs;
}
