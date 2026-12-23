import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tilawa/domain/rules/sleep_timer.dart';
import 'package:tilawa/presentation/player/providers/player_controller.dart';
import 'package:tilawa/presentation/providers/app_providers.dart';
import 'package:tilawa/presentation/settings/providers/settings_controller.dart';

final sleepProvider = NotifierProvider<SleepController, SleepTimer?>(
  SleepController.new,
);

/// The sleep timer. Not persisted: it belongs to tonight.
///
/// A timed stop fades the volume out over the last seconds, pauses, and
/// puts the volume back for next time. "End of surah" is taken by the
/// player when the surah finishes ([takeSurahEnd]).
class SleepController extends Notifier<SleepTimer?> {
  Timer? _tick;

  /// Injected for tests; the wall clock otherwise.
  DateTime Function() now = DateTime.now;

  @override
  SleepTimer? build() {
    ref.onDispose(() => _tick?.cancel());
    return null;
  }

  /// Stop after [minutes] from now.
  void inMinutes(int minutes) =>
      _set(SleepAt(now().add(Duration(minutes: minutes))));

  void afterSurah() => _set(const SleepAfterSurah());

  void cancel() => _set(null);

  void _set(SleepTimer? t) {
    _tick?.cancel();
    _restoreVolume();
    state = t;
    if (t is SleepAt) {
      _tick = Timer.periodic(
        const Duration(milliseconds: 500),
        (_) => _onTick(),
      );
    }
  }

  void _onTick() {
    final t = state;
    if (t is! SleepAt) return;
    final left = t.left(now());
    if (left == Duration.zero) return unawaited(_stop());
    final fade = sleepFade(left);
    if (fade >= 1) return; // not fading yet: leave the volume alone
    final volume = ref.read(settingsProvider).volume;
    unawaited(ref.read(audioEngineProvider).setVolume(volume * fade));
  }

  /// Through the player, not the engine: a surah still loading or the
  /// listener's turn while memorising would start the sound again.
  Future<void> _stop() async {
    _tick?.cancel();
    state = null;
    await ref.read(playerProvider.notifier).pause();
    await ref
        .read(audioEngineProvider)
        .setVolume(ref.read(settingsProvider).volume);
  }

  void _restoreVolume() {
    if (state is SleepAt) {
      unawaited(
        ref
            .read(audioEngineProvider)
            .setVolume(ref.read(settingsProvider).volume),
      );
    }
  }

  /// The surah just ended. True if the timer was waiting for that, in
  /// which case it is used up and playback should stop here.
  bool takeSurahEnd() {
    if (state is! SleepAfterSurah) return false;
    state = null;
    return true;
  }
}
