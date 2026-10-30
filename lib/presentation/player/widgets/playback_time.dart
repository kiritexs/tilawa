import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tilawa/presentation/player/providers/player_controller.dart';
import 'package:tilawa/presentation/providers/app_providers.dart';
import 'package:tilawa/presentation/widgets/common/paced_frames.dart';

/// The one per-frame clock for the whole screen. It publishes the playback
/// position on screen refreshes, at most 60 times a second
/// ([PacedFrames]); the word sweep and the progress bar listen to it
/// instead of each running their own. It only runs while audio plays and
/// the window is visible, so a paused or hidden Tilawa costs nothing.
class PlaybackTime extends ConsumerStatefulWidget {
  const PlaybackTime({super.key, required this.child});

  final Widget child;

  static ValueListenable<int> of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_PlaybackTimeScope>()!.ms;

  @override
  ConsumerState<PlaybackTime> createState() => _PlaybackTimeState();
}

class _PlaybackTimeState extends ConsumerState<PlaybackTime> {
  final _ms = ValueNotifier<int>(0);
  late final _frames = PacedFrames((_) => _publish());
  late final ValueListenable<bool> _visible;

  void _publish() => _ms.value = ref.read(playerProvider.notifier).clock.ms;

  void _sync() {
    final p = ref.read(playerProvider);
    final run = p.playing && !p.buffering && _visible.value;
    if (run && !_frames.isActive) _frames.start();
    if (!run && _frames.isActive) _frames.stop();
    _publish();
  }

  @override
  void initState() {
    super.initState();
    _visible = ref.read(windowServiceProvider).visible..addListener(_sync);
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
  }

  @override
  void dispose() {
    _visible.removeListener(_sync);
    _frames.stop();
    _ms.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Any player change (seek, verse, load) republishes once, even paused.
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
