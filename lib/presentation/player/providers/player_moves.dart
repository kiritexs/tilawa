part of 'player_controller.dart';

/// Going somewhere: to a verse, a word, a point in the recording, another
/// surah or reciter. A part of the controller's library so it shares the
/// controller's internals.
mixin _Moves on _HifzPractice {
  PlaybackClock get clock;
  bool get _following;
  int? get _loopIndex;
  Future<void> load(
    int surah, {
    int? reciterId,
    int startVerse = 1,
    bool autoplay = true,
  });

  /// The listener went to verse [i]: the loop, the practice, the screen and
  /// the place to resume from all follow.
  void _moveTo(int i, List<VerseTiming> timings) {
    final verse = timings[i].verseNumber;
    if (_loopIndex != null) _loopIndex = i;
    _hifzFollow(verse);
    state = state.copyWith(verseIndex: i);
    _settings.update((s) => s.copyWith(verse: verse));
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
    _moveTo(i, timings);
    await _seekMs(timings[i].fromMs);
    if (play && !state.playing) await _play();
  }

  /// Jump to the moment a word is first spoken (click a word to hear it).
  Future<void> seekToWord(int verseIndex, int position) async {
    final timings = state.recitation?.timings;
    if (timings == null || verseIndex >= timings.length || _following) return;
    final t = timings[verseIndex];
    final seg = t.segments.where((s) => s.position == position).firstOrNull;
    _moveTo(verseIndex, timings);
    await _seekMs(seg?.startMs ?? t.fromMs);
    if (!state.playing) await _play();
  }

  Future<void> seekFraction(double f) async {
    final total = state.duration.inMilliseconds;
    final timings = state.recitation?.timings;
    if (total <= 0 || timings == null || timings.isEmpty) return;
    final ms = (total * f.clamp(0.0, 1.0)).round();
    if (!_following) _moveTo(verseIndexAt(timings, ms), timings);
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
}
