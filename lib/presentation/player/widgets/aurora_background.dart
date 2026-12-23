import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/presentation/player/providers/player_controller.dart';
import 'package:tilawa/presentation/providers/app_providers.dart';
import 'package:tilawa/presentation/widgets/common/paced_frames.dart';

/// Slow-drifting light behind the verse, tinted per surah. Drifts while
/// reciting, nearly stills when paused, stops entirely when hidden or
/// under a disabled [TickerMode] (a panel covering it).
///
/// It moves slowly enough to update 30 times a second while reciting and
/// 15 when paused ([PacedFrames]) with no visible difference, instead of
/// redrawing the window at the screen's rate even while paused.
class AuroraBackground extends ConsumerStatefulWidget {
  const AuroraBackground({super.key});

  @override
  ConsumerState<AuroraBackground> createState() => _AuroraBackgroundState();
}

class _AuroraBackgroundState extends ConsumerState<AuroraBackground>
    with TickerProviderStateMixin {
  late final _frames = PacedFrames(_tick);
  final _time = ValueNotifier<double>(0);
  Duration? _last;
  double _speed = 0.15;

  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..value = 1;
  late SurahPalette _from, _to;
  late final ValueNotifier<bool> _visible;

  /// False on themes without an aurora: nothing drifts, so no ticker runs.
  bool _animate = true;
  bool _playing = false;

  /// The ambient [TickerMode]. [PacedFrames] waits on frame callbacks, not
  /// a [Ticker], so it would run on under a disabled one without this.
  bool _ticking = true;

  void _tick(Duration stamp) {
    final last = _last;
    _last = stamp;
    if (!mounted || last == null) return;
    final dt = (stamp - last).inMicroseconds / 1e6;
    final target = _playing ? 1.0 : 0.12;
    _speed += (target - _speed) * math.min(1, dt * 1.5); // ease, no jolt
    _time.value += dt * _speed;
  }

  void _syncTicker() {
    final run = _visible.value && _animate && _ticking;
    if (run) {
      if (!_frames.isActive) _last = null;
      _frames.start(fps: _playing ? 30 : 15);
    } else if (_frames.isActive) {
      _frames.stop();
    }
  }

  @override
  void initState() {
    super.initState();
    final player = ref.read(playerProvider);
    _playing = player.playing;
    _from = _to = SurahPalette.forSurah(player.surah);
    _visible = ref.read(windowServiceProvider).visible
      ..addListener(_syncTicker);
    _syncTicker();
  }

  /// Whether it asks for frames.
  @visibleForTesting
  bool get drifting => _frames.isActive;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ticking = TickerMode.valuesOf(context).enabled;
    if (ticking != _ticking) {
      _ticking = ticking;
      _syncTicker();
    }
  }

  @override
  void dispose() {
    _frames.stop();
    _visible.removeListener(_syncTicker);
    _fade.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(playerProvider.select((p) => p.playing), (_, playing) {
      _playing = playing;
      _syncTicker();
    });
    ref.listen(playerProvider.select((p) => p.surah), (_, surah) {
      _from = SurahPalette.lerp(_from, _to, _fade.value);
      _to = SurahPalette.forSurah(surah);
      _fade.forward(from: 0);
    });
    final colors = context.colors;
    final animate =
        colors.auroraStrength > 0.01 &&
        !MediaQuery.disableAnimationsOf(context);
    if (animate != _animate) {
      _animate = animate;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _syncTicker();
      });
    }
    return RepaintBoundary(
      child: CustomPaint(
        painter: _AuroraPainter(
          colors: colors,
          time: _time,
          fade: _fade,
          palette: () => SurahPalette.lerp(
            _from,
            _to,
            Curves.easeInOut.transform(_fade.value),
          ),
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _AuroraPainter extends CustomPainter {
  _AuroraPainter({
    required this.colors,
    required this.time,
    required this.fade,
    required this.palette,
  }) : super(repaint: Listenable.merge([time, fade]));

  final TilawaColors colors;
  final ValueNotifier<double> time;
  final Animation<double> fade;
  final SurahPalette Function() palette;

  /// The aurora is all soft gradients: painted at a quarter of the
  /// window's size and stretched, it looks the same. Painted full size, its
  /// seven window-sized fills were redrawn on every frame (the renderer,
  /// Impeller, keeps no cache), 120 a second while a word sweeps: with the
  /// rest, 60% of an integrated GPU (2026-10-30). Now it's one stretched
  /// image per frame, repainted only when the aurora moves.
  static const _scale = 0.25;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final w = math.max(1, (size.width * _scale).ceil());
    final h = math.max(1, (size.height * _scale).ceil());
    final recorder = ui.PictureRecorder();
    _paintScene(Canvas(recorder)..scale(w / size.width, h / size.height), size);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(w, h);
    picture.dispose();
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
      Offset.zero & size,
      Paint()..filterQuality = FilterQuality.low,
    );
    // The recorded frame keeps its own reference.
    image.dispose();
  }

  void _paintScene(Canvas canvas, Size size) {
    final p = palette();
    final t = time.value;
    final rect = Offset.zero & size;
    final d = math.max(size.width, size.height);
    final s = colors.auroraStrength;
    final dark = colors.brightness == Brightness.dark;

    canvas.drawRect(
      rect,
      Paint()
        ..color = Color.lerp(
          colors.background,
          dark ? p.deep : p.mid,
          (dark ? 0.45 : 0.12) * s,
        )!,
    );
    if (!dark) {
      _paperEdges(canvas, rect);
      if (s <= 0.01) return;
    }

    void blob(double x, double y, double r, Color c, double alpha) {
      // On light pages the surah's colours are washed into pastels.
      if (!dark) c = Color.lerp(c, colors.background, 0.3)!;
      alpha *= s;
      final center = Offset(x * size.width, y * size.height);
      canvas.drawCircle(
        center,
        r * d,
        Paint()
          ..shader = RadialGradient(
            colors: [
              c.withValues(alpha: alpha),
              c.withValues(alpha: alpha * 0.35),
              c.withValues(alpha: 0),
            ],
            stops: const [0, 0.45, 1],
          ).createShader(Rect.fromCircle(center: center, radius: r * d)),
      );
    }

    // Lissajous drift: incommensurate speeds so the pattern never repeats.
    blob(
      0.22 + 0.18 * math.sin(t * 0.21),
      0.18 + 0.10 * math.cos(t * 0.17),
      0.78,
      p.mid,
      0.55,
    );
    blob(
      0.85 + 0.12 * math.cos(t * 0.13),
      0.55 + 0.20 * math.sin(t * 0.19),
      0.70,
      p.deep,
      0.85,
    );
    blob(
      0.55 + 0.25 * math.sin(t * 0.11 + 1.7),
      0.92 + 0.08 * math.cos(t * 0.23),
      0.62,
      p.mid,
      0.40,
    );
    blob(
      0.70 + 0.20 * math.cos(t * 0.29 + 0.6),
      0.25 + 0.15 * math.sin(t * 0.07),
      0.42,
      p.glow,
      0.16,
    );
    if (!dark) return;

    // Legibility: darken toward the edges and the controls.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x33000000), Color(0x00000000), Color(0x8C000000)],
          stops: [0, 0.45, 1],
        ).createShader(rect),
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          radius: 1.1,
          colors: [
            const Color(0x00000000),
            Colors.black.withValues(alpha: 0.45),
          ],
        ).createShader(rect),
    );
  }

  /// Paper themes: a faint warm shade toward the edges, like a page.
  void _paperEdges(Canvas canvas, Rect rect) {
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          radius: 1.05,
          colors: [colors.stroke.withValues(alpha: 0), colors.stroke],
          stops: const [0.55, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_AuroraPainter old) => old.colors != colors;
}
