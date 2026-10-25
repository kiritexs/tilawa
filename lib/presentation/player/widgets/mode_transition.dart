import 'dart:async';
import 'dart:ui' show ImageFilter, lerpDouble;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Switches the window between its modes (full, mini, floating lyrics)
/// like a camera move: when the window shrinks the view pulls back (the
/// old layout recedes into a blur, the new one settles in from a little
/// larger), when it grows the view pushes in. The window's size changes
/// at the midpoint, while nothing is visible, and the new layout takes
/// over then, so no layout is ever shown at a size it wasn't made for.
///
/// The window itself jumps to its new size: resizing a native window frame
/// by frame stutters on Windows and isn't allowed on Wayland. All the
/// motion is Flutter's own drawing, so it runs at the display's rate.
class ModeTransition {
  _ModeVeilState? _veil;

  static const _out = Duration(milliseconds: 220);
  static const _in = Duration(milliseconds: 450);

  /// The longest wait for the window's new size to reach Flutter.
  static const _settleLimit = Duration(milliseconds: 250);

  /// The veil's current opacity, for tests.
  @visibleForTesting
  double get veilOpacity => _veil?._opacity ?? 1;

  /// Runs [change] (the window's resize or reshape) and [present] (the
  /// layout switch) at the midpoint of the move. [shrinking]: the window
  /// gets smaller (into mini or the floating lyrics). Then the layout
  /// switches before the window changes, since the smaller layout fits the
  /// bigger window but not the other way round, and the view pulls back.
  ///
  /// Without [animate] (the window is hidden in the tray, where no frames
  /// are drawn to time a move), with animations turned off in the OS, or
  /// before the screen is built, it does both straight away, in the same
  /// order.
  Future<void> run({
    required Future<void> Function() change,
    required void Function() present,
    required bool shrinking,
    bool animate = true,
  }) async {
    final veil = _veil;
    if (!animate || veil == null || !veil.animates) {
      if (shrinking) present();
      await change();
      if (!shrinking) present();
      return;
    }
    await veil.leave(_out, shrinking: shrinking);
    // The window jumps here, with the content at 2%: whatever frame the
    // system shows until Flutter's first one at the new size is the
    // window's own background. (Hiding the window for the jump instead let
    // the desktop show through for up to 0.4 s.)
    final resized = veil.nextMetricsChange();
    if (shrinking) present();
    await change();
    if (!shrinking) present();
    // Let the new size arrive and the new layout draw once at it.
    await resized.timeout(_settleLimit, onTimeout: () {});
    await WidgetsBinding.instance.endOfFrame.timeout(
      _settleLimit,
      onTimeout: () {},
    );
    await veil.arrive(_in);
  }
}

final modeTransitionProvider = Provider<ModeTransition>(
  (_) => ModeTransition(),
);

/// The camera move [ModeTransition] runs, around the whole window's
/// content. At rest it adds nothing to the tree's painting.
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
  bool _shrinking = true;
  Completer<void>? _metrics;
  bool _reduceMotion = false;

  /// How far the content fades out: not quite to nothing. With nothing
  /// visible, Windows never presented a frame at the window's new size and
  /// kept showing the last one, stretched to the new window (the full
  /// player squashed into the lyrics strip, a third of the window empty
  /// after it). At 2% the frames still go out and nothing shows.
  static const _faded = 0.02;

  /// How far the view travels: the receding side shrinks to 92%, the
  /// approaching side grows to 106%.
  static const _near = 1.06;
  static const _far = 0.92;
  static const _blur = 8.0;

  bool get animates => !_reduceMotion;

  /// 0 at rest, 1 fully away (faded, blurred, moved).
  double get _away => switch (_phase) {
    _Phase.rest => 0,
    _Phase.leaving => Curves.easeInCubic.transform(_t.value),
    // Fast, then a long gentle settle.
    _Phase.arriving => 1 - const Cubic(0.16, 1, 0.3, 1).transform(_t.value),
  };

  double get _opacity => lerpDouble(1, _faded, _away)!;

  /// Leaving, the old view moves away from the window's new size (back
  /// when it shrinks, forward when it grows); arriving, the new view comes
  /// from the other side, so the motion reads as one camera move.
  double get _scale {
    final leaving = _phase == _Phase.leaving;
    final end = _shrinking == leaving ? _far : _near;
    return lerpDouble(1, end, _away)!;
  }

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

  Future<void> leave(Duration d, {required bool shrinking}) {
    _shrinking = shrinking;
    return _play(_Phase.leaving, d);
  }

  Future<void> arrive(Duration d) async {
    await _play(_Phase.arriving, d);
    if (mounted) setState(() => _phase = _Phase.rest);
  }

  /// Runs one phase from its start. If frames stop (the window was hidden
  /// meanwhile), it jumps to the end rather than leave the move waiting.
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

  /// The same widgets at rest and in motion (a changing shape would
  /// rebuild the whole screen and lose its state); at rest they're
  /// neutral: opacity 1 adds no layer, the blur is off, the scale is 1.
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _t,
    child: widget.child,
    builder: (context, child) {
      final sigma = _blur * _away;
      return Opacity(
        opacity: _opacity,
        child: ImageFiltered(
          enabled: sigma > 0.1,
          imageFilter: ImageFilter.blur(
            sigmaX: sigma,
            sigmaY: sigma,
            tileMode: TileMode.decal,
          ),
          child: Transform.scale(scale: _scale, child: child),
        ),
      );
    },
  );
}
