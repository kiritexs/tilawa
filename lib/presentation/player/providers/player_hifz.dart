part of 'player_controller.dart';

/// Memorisation practice (hifz) for [PlayerController]: the sequencing
/// rule is `hifzNext` (domain); this drives the audio through it. A part
/// of the controller's library so it shares the controller's internals.
mixin _HifzPractice on Notifier<PlayerState> {
  AudioEngine get _engine;
  SettingsController get _settings;
  Future<void> _seekMs(int ms);
  Future<void> _play();
  set _loopIndex(int? index);

  /// The listener's turn to recite, and a short hold after each step so
  /// stale position reports don't trigger it twice.
  Timer? _hifzTurn;
  final _hifzHold = Stopwatch();

  /// Practise [plan] (a range of the current surah) from its first verse.
  Future<void> startHifz(HifzPlan plan) async {
    final timings = state.recitation?.timings;
    if (!state.canPractise || timings == null || plan.surah != state.surah) {
      return;
    }
    final i = timings.indexWhere((t) => t.verseNumber == plan.fromVerse);
    if (i < 0) return;
    _hifzTurn?.cancel();
    _loopIndex = null;
    _settings.update(
      (s) => s.copyWith(
        hifzVerseRepeats: plan.verseRepeats,
        hifzRangeRepeats: plan.rangeRepeats,
        hifzGap: plan.gap,
      ),
    );
    state = state.copyWith(
      hifz: plan,
      hifzAt: HifzProgress(verse: plan.fromVerse),
      hifzWaiting: false,
      verseIndex: i,
    );
    _hifzHold
      ..reset()
      ..start();
    await _seekMs(timings[i].fromMs);
    if (!state.playing) await _play();
  }

  /// The listener's turn is over, without the player going on by itself.
  void _endTurn() {
    _hifzTurn?.cancel();
    if (state.hifzWaiting) state = state.copyWith(hifzWaiting: false);
  }

  void stopHifz() {
    _hifzTurn?.cancel();
    if (state.hifz == null) return;
    // "Repeat verse" chosen while practising is for the verse heard now.
    _loopIndex = null;
    state = state.copyWith(clearHifz: true);
  }

  /// The listener moved to [verse] themselves: practise from there if it's
  /// in the range, stop practising if it isn't.
  void _hifzFollow(int verse) {
    final plan = state.hifz;
    if (plan == null) return;
    if (!plan.contains(verse)) return stopHifz();
    _hifzTurn?.cancel();
    _hifzHold
      ..reset()
      ..start();
    state = state.copyWith(
      hifzAt: HifzProgress(verse: verse, pass: state.hifzAt?.pass ?? 1),
      hifzWaiting: false,
    );
  }

  /// Runs on every position report while practising. True when it took
  /// over (moved the audio, or is waiting for the listener).
  bool _hifzTick(int ms, List<VerseTiming> timings, {bool ended = false}) {
    final plan = state.hifz!;
    final at = state.hifzAt!;
    if (state.hifzWaiting) return true;
    final i = timings.indexWhere((t) => t.verseNumber == at.verse);
    if (i < 0) {
      stopHifz();
      return false;
    }
    final t = timings[i];
    final recent = _hifzHold.isRunning && _hifzHold.elapsedMilliseconds < 600;
    // Some recordings have seconds of silence between two verses: the way
    // to this one starts where the one before ended.
    final since = i == 0 ? t.fromMs : math.min(t.fromMs, timings[i - 1].toMs);
    if (!ended && !recent && (ms < since - 800 || ms > t.toMs + 1500)) {
      // The listener moved: follow them inside the range, stop outside it.
      final v = timings[verseIndexAt(timings, ms)].verseNumber;
      if (plan.contains(v)) {
        state = state.copyWith(
          hifzAt: HifzProgress(verse: v, pass: at.pass),
        );
      } else {
        stopHifz();
      }
      return false;
    }
    if (recent || (!ended && ms < t.toMs - 40)) return false;

    _hifzHold
      ..reset()
      ..start();
    switch (hifzNext(plan, at)) {
      case HifzDone():
        stopHifz();
        unawaited(_engine.pause());
      case HifzPlay(:final progress, :final pause):
        final j = timings.indexWhere((x) => x.verseNumber == progress.verse);
        if (j < 0) {
          stopHifz();
          return false;
        }
        final next = timings[j];
        final wait = pause
            ? hifzPause(plan.gap, t.toMs - t.fromMs)
            : Duration.zero;
        state = state.copyWith(
          hifzAt: progress,
          verseIndex: j,
          hifzWaiting: wait > Duration.zero,
        );
        _settings.update((s) => s.copyWith(verse: next.verseNumber));
        if (wait == Duration.zero) {
          // The next verse simply follows on; anything else is a jump.
          if (j != i + 1 || ended) unawaited(_seekMs(next.fromMs));
          if (ended) unawaited(_play());
        } else {
          unawaited(_engine.pause().then((_) => _seekMs(next.fromMs)));
          _hifzTurn?.cancel();
          _hifzTurn = Timer(wait, () {
            if (state.hifz == null || !state.hifzWaiting) return;
            state = state.copyWith(hifzWaiting: false);
            _hifzHold
              ..reset()
              ..start();
            _play();
          });
        }
    }
    return true;
  }
}
