/// Memorisation practice (hifz): a range of verses, each verse heard
/// [verseRepeats] times, the whole range [rangeRepeats] times, with an
/// optional pause after each hearing for the listener to recite it back.
class HifzPlan {
  const HifzPlan({
    required this.surah,
    required this.fromVerse,
    required this.toVerse,
    this.verseRepeats = 3,
    this.rangeRepeats = 1,
    this.gap = HifzGap.none,
  }) : assert(fromVerse <= toVerse);

  final int surah;
  final int fromVerse;
  final int toVerse;

  /// Hearings of each verse before moving on (1 = once).
  final int verseRepeats;

  /// Passes over the whole range; 0 = until stopped.
  final int rangeRepeats;
  final HifzGap gap;

  bool contains(int verse) => verse >= fromVerse && verse <= toVerse;
}

/// The pause after each hearing.
enum HifzGap {
  none,

  /// A short breath (3 s).
  short,

  /// As long as the verse itself: time to recite it back.
  recite,
}

/// Where the practice is.
class HifzProgress {
  const HifzProgress({required this.verse, this.hearing = 1, this.pass = 1});

  final int verse;

  /// 1-based hearing of [verse] in this pass.
  final int hearing;

  /// 1-based pass over the range.
  final int pass;
}

/// What the player does when a verse of the practice has finished.
sealed class HifzStep {
  const HifzStep();
}

/// Play [verse] (again or next), after [pause].
class HifzPlay extends HifzStep {
  const HifzPlay(this.progress, {required this.pause});
  final HifzProgress progress;
  final bool pause;
}

/// The practice is complete.
class HifzDone extends HifzStep {
  const HifzDone();
}

/// The next step after [at] has been heard in full.
HifzStep hifzNext(HifzPlan plan, HifzProgress at) {
  final pause = plan.gap != HifzGap.none;
  if (at.hearing < plan.verseRepeats) {
    return HifzPlay(
      HifzProgress(verse: at.verse, hearing: at.hearing + 1, pass: at.pass),
      pause: pause,
    );
  }
  if (at.verse < plan.toVerse) {
    return HifzPlay(
      HifzProgress(verse: at.verse + 1, pass: at.pass),
      pause: pause,
    );
  }
  if (plan.rangeRepeats == 0 || at.pass < plan.rangeRepeats) {
    return HifzPlay(
      HifzProgress(verse: plan.fromVerse, pass: at.pass + 1),
      pause: pause,
    );
  }
  return const HifzDone();
}

/// How long to wait after a hearing of a verse that lasted [verseMs].
Duration hifzPause(HifzGap gap, int verseMs) => switch (gap) {
  HifzGap.none => Duration.zero,
  HifzGap.short => const Duration(seconds: 3),
  // Reciting back takes about as long as hearing, plus a moment to start.
  HifzGap.recite => Duration(milliseconds: (verseMs * 1.1).round() + 1000),
};
