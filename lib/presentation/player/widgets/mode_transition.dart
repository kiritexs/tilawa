import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Switches the window between its modes (full, mini, floating lyrics)
/// with a quick fade: the content fades out, the window's size changes and
/// the new layout takes over while nothing is visible, then it fades back
/// in. No layout is ever shown at a size it wasn't made for, and the fade
/// hides the moment the window jumps to its new size.
///
/// The window itself jumps: resizing a native window frame by frame
/// stutters on Windows and isn't allowed on Wayland.
///
/// A plain fade since 2026-10-30 (owner's choice). It was a "camera move"
/// with a blur and a zoom; the blur cost an integrated GPU the most, for
/// little.
class ModeTransition {
  _ModeVeilState? _veil;

  static const _out = Duration(milliseconds: 120);
  static const _in = Duration(milliseconds: 180);

  /// The longest wait for the window's new size to reach Flutter.
  static const _settleLimit = Duration(milliseconds: 250);

  /// The veil's current opacity, for tests.
  @visibleForTesting
  double get veilOpacity => _veil?._opacity ?? 1;

  /// Runs [change] (the window's resize or reshape) and [present] (the
  /// layout switch) while the content is faded out. [shrinking]: the
  /// window gets smaller (into mini or the floating lyrics). Then the
  /// layout switches before the window changes, since the smaller layout
  /// fits the bigger window but not the other way round.
  ///
  /// Without [animate] (the window is hidden in the tray, where no frames
  /// are drawn to time a fade), with animations turned off in the OS, or
  /// before the screen is built, it does both straight away, in the same
  /// order.
  Future<void> run({
    required Future<void> Function() change,
    required void Function() present,
    required bool shrinking,
    bool animate = true,
  }) async {
    final veil = _veil;
    // The layout switches even if the window refuses: the settings have
    // moved on, and either layout works at either size.
    Future<void> swap() async {
      if (shrinking) present();
      try {
        await change();
      } finally {
        if (!shrinking) present();
      }
    }

    if (!animate || veil == null || !veil.animates) return swap();
    await veil.leave(_out);
    // The window jumps here, with the content at 2%: whatever frame the
    // system shows until Flutter's first one at the new size is the
    // window's own background. (Hiding the window for the jump instead let
    // the desktop show through for up to 0.4 s.)
    final resized = veil.nextMetricsChange();
    try {
      await swap();
      // Let the new size arrive and the new layout draw once at it.
      await resized.timeout(_settleLimit, onTimeout: () {});
      await WidgetsBinding.instance.endOfFrame.timeout(
        _settleLimit,
        onTimeout: () {},
      );
    } finally {
      // Whatever happened, or Tilawa stays at 2% for good.
      await veil.arrive(_in);
    }
  }
}

final modeTransitionProvider = Provider<ModeTransition>(
  (_) => ModeTransition(),
);

/// The fade [ModeTransition] runs, around the whole window's content. At
/// rest it adds nothing to the tree's painting.
class ModeVeil extends ConsumerStatefulWidget {
  const ModeVeil({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<ModeVeil> createState() => _ModeVeilState();
}

enum _Phase { rest, leaving, arriving }

class _ModeVeilState extends ConsumerState<ModeVeil>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  /// 0 → 1 through the current phase.
  late final _t = AnimationController(vsync: this);
  late final ModeTransition _transition;
  _Phase _phase = _Phase.rest;
  Completer<void>? _metrics;
  bool _reduceMotion = false;

  /// How far the content fades out: not quite to nothing. With nothing
  /// visible, Windows never presented a frame at the window's new size and
  /// kept showing the last one, stretched to the new window (the full
  /// player squashed into the lyrics strip, a third of the window empty
  /// after it). At 2% the frames still go out and nothing shows.
  static const _faded = 0.02;

  bool get animates => !_reduceMotion;

  /// 0 at rest, 1 fully faded.
  double get _away => switch (_phase) {
    _Phase.rest => 0,
    _Phase.leaving => Curves.easeIn.transform(_t.value),
    _Phase.arriving => 1 - Curves.easeOut.transform(_t.value),
  };

  double get _opacity => lerpDouble(1, _faded, _away)!;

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
    _t.dispose();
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

  Future<void> leave(Duration d) => _play(_Phase.leaving, d);

  Future<void> arrive(Duration d) async {
    await _play(_Phase.arriving, d);
    if (mounted) setState(() => _phase = _Phase.rest);
  }

  /// Runs one phase from its start. If frames stop (the window was hidden
  /// meanwhile), it jumps to the end rather than leave the fade waiting.
  Future<void> _play(_Phase phase, Duration d) async {
    if (!mounted) return;
    setState(() => _phase = phase);
    _t.value = 0;
    try {
      await _t
          .animateTo(1, duration: d, curve: Curves.linear)
          .orCancel
          .timeout(d * 3);
    } on Object {
      if (mounted) _t.value = 1;
    }
  }

  /// The same widget at rest and in motion (a changing shape would
  /// rebuild the whole screen and lose its state); at rest it's neutral:
  /// opacity 1 adds no layer.
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _t,
    child: widget.child,
    builder: (context, child) => Opacity(opacity: _opacity, child: child),
  );
}
