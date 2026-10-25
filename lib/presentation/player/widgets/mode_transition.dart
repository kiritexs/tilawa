import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Switches the window between its modes (full, mini, floating lyrics)
/// without ever showing a layout at a size it wasn't made for: the content
/// fades out, the window changes and the new layout takes over while
/// nothing is visible, then the content fades back in.
///
/// The window itself jumps to its new size: resizing a native window frame
/// by frame flickers on Windows and isn't allowed on Wayland. The fade
/// hides the jump.
class ModeTransition {
  _ModeVeilState? _veil;

  static const _out = Duration(milliseconds: 120);
  static const _in = Duration(milliseconds: 200);

  /// The longest wait for the window's new size to reach Flutter.
  static const _settleLimit = Duration(milliseconds: 250);

  /// Runs [change] (the window's resize or reshape) and [present] (the
  /// layout switch) under the fade. [presentFirst] switches the layout
  /// before the window changes: right when the window shrinks, since the
  /// smaller layout fits the bigger window but not the other way round.
  ///
  /// Without [animate] (the window is hidden in the tray, where no frames
  /// are drawn to time a fade), with animations turned off in the OS, or
  /// before the screen is built, it does both straight away, in the same
  /// order.
  Future<void> run({
    required Future<void> Function() change,
    required void Function() present,
    required bool presentFirst,
    bool animate = true,
  }) async {
    final veil = _veil;
    if (!animate || veil == null || !veil.animates) {
      if (presentFirst) present();
      await change();
      if (!presentFirst) present();
      return;
    }
    await veil.fadeOut(_out);
    final resized = veil.nextMetricsChange();
    if (presentFirst) present();
    await change();
    if (!presentFirst) present();
    // Let the new size arrive and the new layout draw once at it.
    await resized.timeout(_settleLimit, onTimeout: () {});
    await WidgetsBinding.instance.endOfFrame.timeout(
      _settleLimit,
      onTimeout: () {},
    );
    await veil.fadeIn(_in);
  }
}

final modeTransitionProvider = Provider<ModeTransition>(
  (_) => ModeTransition(),
);

/// The fade [ModeTransition] runs, around the whole window's content.
class ModeVeil extends ConsumerStatefulWidget {
  const ModeVeil({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<ModeVeil> createState() => _ModeVeilState();
}

class _ModeVeilState extends ConsumerState<ModeVeil>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final _shown = AnimationController(vsync: this, value: 1);
  late final _scale = Tween<double>(begin: 0.985, end: 1).animate(_shown);
  late final ModeTransition _transition;
  Completer<void>? _metrics;
  bool _reduceMotion = false;

  bool get animates => !_reduceMotion;

  @override
  void initState() {
    super.initState();
    _transition = ref.read(modeTransitionProvider).._veil = this;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void dispose() {
    if (identical(_transition._veil, this)) _transition._veil = null;
    WidgetsBinding.instance.removeObserver(this);
    _metrics?.complete();
    _shown.dispose();
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    _metrics?.complete();
    _metrics = null;
  }

  /// Completes when the window's size (or scale) next changes.
  Future<void> nextMetricsChange() {
    _metrics?.complete();
    return (_metrics = Completer<void>()).future;
  }

  /// How far the content fades out: not quite to nothing. With nothing
  /// visible, Windows never presented a frame at the window's new size and
  /// kept showing the last one, stretched to the new window (the full
  /// player squashed into the lyrics strip, a third of the window empty
  /// after it). At 2% the frames still go out and nothing shows.
  static const _faded = 0.02;

  Future<void> fadeOut(Duration d) => _animate(_faded, d, Curves.easeInCubic);
  Future<void> fadeIn(Duration d) => _animate(1, d, Curves.easeOutCubic);

  /// If frames stop (the window was hidden meanwhile), jump to the end
  /// rather than leave the transition waiting.
  Future<void> _animate(double to, Duration d, Curve curve) async {
    if (!mounted) return;
    try {
      await _shown
          .animateTo(to, duration: d, curve: curve)
          .orCancel
          .timeout(d * 3);
    } on Object {
      if (mounted) _shown.value = to;
    }
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _shown,
    child: ScaleTransition(scale: _scale, child: widget.child),
  );
}
