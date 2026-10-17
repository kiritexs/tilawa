/// When playback should stop for the night.
sealed class SleepTimer {
  const SleepTimer();
}

/// Stop at [at] (wall clock).
class SleepAt extends SleepTimer {
  const SleepAt(this.at);
  final DateTime at;

  Duration left(DateTime now) =>
      at.isAfter(now) ? at.difference(now) : Duration.zero;
}

/// Stop when the current surah ends.
class SleepAfterSurah extends SleepTimer {
  const SleepAfterSurah();
}

/// The volume (0..1 of the user's level) while the timer runs out: full
/// until the last [fade], then down to silence, so sleep isn't broken by
/// an abrupt stop.
double sleepFade(Duration left, {Duration fade = const Duration(seconds: 12)}) {
  if (left >= fade) return 1;
  if (left <= Duration.zero) return 0;
  return left.inMilliseconds / fade.inMilliseconds;
}
