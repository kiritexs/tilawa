import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tilawa/presentation/player/providers/player_controller.dart';
import 'package:tilawa/presentation/providers/app_providers.dart';
import 'package:tilawa/presentation/widgets/common/paced_frames.dart';

/// The one per-frame clock for the whole screen. A single ticker publishes
/// the playback position; the word sweep and the progress bar listen to it
/// instead of each running their own. It only ticks while audio plays and
/// the window is visible, so a paused or hidden Tilawa costs nothing, and
/// not while [running] is false (a panel covers what it drives).
///
/// A [Ticker], at the screen's rate. Capping it at 60 with [PacedFrames]
/// was tried (2026-10-30) and dropped: Windows slows the timers of an app
/// that isn't in front, as the floating lyrics usually aren't, and the
/// sweep fell to 2 frames a second. Each frame is cheap instead (WordView).
class PlaybackTime extends ConsumerStatefulWidget {
  const PlaybackTime({super.key, this.running = true, required this.child});

  /// False while nothing it drives can be seen.
  final bool running;
  final Widget child;

  static ValueListenable<int> of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_PlaybackTimeScope>()!.ms;

  @override
  ConsumerState<PlaybackTime> createState() => _PlaybackTimeState();
}

class _PlaybackTimeState extends ConsumerState<PlaybackTime>
    with SingleTickerProviderStateMixin {
  final _ms = ValueNotifier<int>(0);
  late final Ticker _ticker = createTicker((_) => _publish());
  late final ValueListenable<bool> _visible;
  late final ValueListenable<int> _moved;

  void _publish() {
    if (mounted) _ms.value = ref.read(playerProvider.notifier).clock.ms;
  }

  void _sync() {
    final p = ref.read(playerProvider);
    final run = widget.running && p.playing && !p.buffering && _visible.value;
    if (run && !_ticker.isActive) _ticker.start();
    if (!run && _ticker.isActive) _ticker.stop();
    _publish();
  }

  @override
  void initState() {
    super.initState();
    _visible = ref.read(windowServiceProvider).visible..addListener(_sync);
    _moved = ref.read(playerProvider.notifier).clock.moved
      ..addListener(_publish);
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
  }

  @override
  void didUpdateWidget(PlaybackTime old) {
    super.didUpdateWidget(old);
    if (old.running != widget.running) _sync();
  }

  @override
  void dispose() {
    _visible.removeListener(_sync);
    _moved.removeListener(_publish);
    _ticker.dispose();
    _ms.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Any player change (verse, load) republishes once, even paused; so
    // does every jump of the clock.
    ref.listen(playerProvider, (_, _) => _sync());
    return _PlaybackTimeScope(ms: _ms, child: widget.child);
  }
}

class _PlaybackTimeScope extends InheritedWidget {
  const _PlaybackTimeScope({required this.ms, required super.child});
  final ValueListenable<int> ms;

  @override
  bool updateShouldNotify(_PlaybackTimeScope old) => old.ms != ms;
}
