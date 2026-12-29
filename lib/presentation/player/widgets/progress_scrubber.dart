import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/core/theme/app_typography.dart';
import 'package:tilawa/domain/entities/recitation.dart';
import 'package:tilawa/domain/rules/timeline.dart';
import 'package:tilawa/presentation/l10n/l10n.dart';
import 'package:tilawa/presentation/player/player_labels.dart';
import 'package:tilawa/presentation/player/providers/player_controller.dart';
import 'package:tilawa/presentation/player/widgets/playback_time.dart';

/// The surah's timeline. Thickens on hover and names the verse under the
/// cursor, so you can aim for "the one with the long pause" by number.
class ProgressScrubber extends ConsumerStatefulWidget {
  const ProgressScrubber({super.key, this.showTimes = true});

  final bool showTimes;

  @override
  ConsumerState<ProgressScrubber> createState() => _ProgressScrubberState();
}

class _ProgressScrubberState extends ConsumerState<ProgressScrubber> {
  double? _hoverX;
  double? _dragFraction;

  /// The label follows a drag that leaves the bar, then goes with it.
  bool _over = false;

  void _endDrag() => setState(() {
    _dragFraction = null;
    if (!_over) _hoverX = null;
  });

  @override
  Widget build(BuildContext context) {
    final time = PlaybackTime.of(context);
    final p = ref.watch(
      playerProvider.select(
        (s) => (s.duration.inMilliseconds, s.recitation, s.surah),
      ),
    );
    final total = p.$1;
    final colors = context.colors;
    final glow = colors.glowFor(SurahPalette.forSurah(p.$3));
    final timeStyle = _timeStyle.copyWith(color: colors.textTertiary);
    final labelWidth = MediaQuery.textScalerOf(context).scale(_labelWidth);

    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        double fracAt(double x) => (x / w).clamp(0.0, 1.0);

        // What's under the cursor: the verse when the recording is timed
        // ("Verse 39": "27:39" next to the play times read as a time), or
        // the time when it's audio only, whose verse places are a guess.
        String? hoverLabel;
        final rec = p.$2;
        if (_hoverX != null && total > 0 && rec != null) {
          final ms = (fracAt(_hoverX!) * total).round();
          hoverLabel = rec.sync == SyncQuality.none || rec.timings.isEmpty
              ? formatTime(ms)
              : context.l10n.scrubberVerse(
                  rec.timings[verseIndexAt(rec.timings, ms)].verseNumber,
                );
        }

        final hovering = _hoverX != null || _dragFraction != null;
        final bar = MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => _over = true,
          onHover: (e) => setState(() => _hoverX = e.localPosition.dx),
          onExit: (_) {
            _over = false;
            if (_dragFraction == null) setState(() => _hoverX = null);
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (e) => ref
                .read(playerProvider.notifier)
                .seekFraction(fracAt(e.localPosition.dx)),
            onHorizontalDragUpdate: (e) => setState(() {
              _hoverX = e.localPosition.dx.clamp(0.0, w);
              _dragFraction = fracAt(e.localPosition.dx);
            }),
            onHorizontalDragCancel: _endDrag,
            onHorizontalDragEnd: (_) {
              final f = _dragFraction;
              _endDrag();
              if (f != null) ref.read(playerProvider.notifier).seekFraction(f);
            },
            child: SizedBox(
              height: 18,
              width: double.infinity,
              child: ValueListenableBuilder<int>(
                valueListenable: time,
                builder: (_, ms, _) {
                  final f =
                      _dragFraction ??
                      (total <= 0 ? 0.0 : (ms / total).clamp(0.0, 1.0));
                  return CustomPaint(
                    painter: _BarPainter(
                      fraction: f,
                      thick: hovering,
                      glow: glow,
                      colors: colors,
                      hoverX: _hoverX,
                    ),
                  );
                },
              ),
            ),
          ),
        );

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: MediaQuery.textScalerOf(context).scale(16),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  if (hoverLabel != null)
                    Positioned(
                      left: (_hoverX! - labelWidth / 2).clamp(
                        0.0,
                        w - labelWidth,
                      ),
                      width: labelWidth,
                      child: Text(
                        hoverLabel,
                        textAlign: TextAlign.center,
                        style: AppTypography.ui(
                          10.5,
                          weight: FontWeight.w700,
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            _ForReaders(time: time, total: total, child: bar),
            if (widget.showTimes)
              ValueListenableBuilder<int>(
                valueListenable: time,
                // Like the bar, from left to right in any language.
                builder: (_, ms, _) => Row(
                  textDirection: TextDirection.ltr,
                  children: [
                    Text(formatTime(ms), style: timeStyle),
                    const Spacer(),
                    Text(
                      '-${formatTime((total - ms).clamp(0, total))}',
                      textDirection: TextDirection.ltr,
                      style: timeStyle,
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

/// A slider for screen readers, by steps of 5%. Its value follows the
/// playback, a few seconds at a time and not by the frame.
class _ForReaders extends ConsumerStatefulWidget {
  const _ForReaders({
    required this.time,
    required this.total,
    required this.child,
  });

  final ValueListenable<int> time;
  final int total;
  final Widget child;

  @override
  ConsumerState<_ForReaders> createState() => _ForReadersState();
}

class _ForReadersState extends ConsumerState<_ForReaders> {
  static const _everyMs = 5000;
  int _said = 0;

  void _follow() {
    if ((widget.time.value - _said).abs() >= _everyMs) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    widget.time.addListener(_follow);
  }

  @override
  void didUpdateWidget(_ForReaders old) {
    super.didUpdateWidget(old);
    if (old.time == widget.time) return;
    old.time.removeListener(_follow);
    widget.time.addListener(_follow);
  }

  @override
  void dispose() {
    widget.time.removeListener(_follow);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final time = widget.time, total = widget.total;
    _said = time.value;
    void step(double by) {
      if (total <= 0) return;
      ref
          .read(playerProvider.notifier)
          .seekFraction((time.value / total + by).clamp(0.0, 1.0));
    }

    String at(double by) => formatTime(
      (_said + total * by).round().clamp(0, total > 0 ? total : 0),
    );
    return Semantics(
      container: true, // not one text with the times below it
      slider: true,
      label: context.l10n.scrubberLabel,
      value: at(0),
      increasedValue: at(0.05),
      decreasedValue: at(-0.05),
      onIncrease: () => step(0.05),
      onDecrease: () => step(-0.05),
      child: ExcludeSemantics(child: widget.child),
    );
  }
}

/// Room for "Verse 286" / "الآية 286" at the label's size.
const _labelWidth = 76.0;

final _timeStyle = AppTypography.ui(
  10.5,
  weight: FontWeight.w600,
).copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

class _BarPainter extends CustomPainter {
  _BarPainter({
    required this.fraction,
    required this.thick,
    required this.glow,
    required this.colors,
    this.hoverX,
  });

  final double fraction;
  final bool thick;
  final Color glow;
  final TilawaColors colors;
  final double? hoverX;

  @override
  void paint(Canvas canvas, Size size) {
    final h = thick ? 6.0 : 3.0;
    final y = size.height / 2;
    final track = RRect.fromLTRBR(
      0,
      y - h / 2,
      size.width,
      y + h / 2,
      Radius.circular(h),
    );
    canvas.drawRRect(track, Paint()..color = colors.glassStrong);
    if (hoverX != null) {
      canvas.drawRRect(
        RRect.fromLTRBR(0, y - h / 2, hoverX!, y + h / 2, Radius.circular(h)),
        Paint()..color = colors.glass,
      );
    }
    final x = size.width * fraction;
    final fill = RRect.fromLTRBR(
      0,
      y - h / 2,
      x,
      y + h / 2,
      Radius.circular(h),
    );
    canvas.drawRRect(
      fill,
      Paint()
        ..shader = LinearGradient(
          colors: [glow.withValues(alpha: 0.75), colors.wordActive],
        ).createShader(fill.outerRect),
    );
    if (thick) {
      canvas.drawCircle(
        Offset(x, y),
        6.5,
        Paint()
          ..color = glow.withValues(alpha: 0.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
      canvas.drawCircle(Offset(x, y), 5, Paint()..color = colors.wordActive);
    }
  }

  @override
  bool shouldRepaint(_BarPainter o) =>
      o.fraction != fraction ||
      o.thick != thick ||
      o.hoverX != hoverX ||
      o.glow != glow ||
      o.colors != colors;
}
