import 'dart:async';
import 'package:flutter/foundation.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/core/theme/app_typography.dart';
import 'package:tilawa/domain/entities/quran.dart';
import 'package:tilawa/presentation/l10n/l10n.dart';
import 'package:tilawa/presentation/player/player_labels.dart';
import 'package:tilawa/presentation/player/widgets/word_view.dart';
import 'package:tilawa/presentation/widgets/common/quran_text.dart';

/// One verse, laid out right-to-left and centred. Long verses scroll by
/// themselves to keep the spoken line in view, like synced lyrics.
class VerseView extends StatefulWidget {
  const VerseView({
    super.key,
    required this.verse,
    required this.activeWord,
    required this.progress,
    required this.fontSize,
    required this.face,
    required this.glow,
    required this.onWordTap,
    this.onCopy,
  });

  final Verse verse;

  /// 1-based position being spoken; 0 = the verse hasn't started.
  final int activeWord;
  final ValueListenable<double> progress;
  final double fontSize;
  final QuranFace face;
  final Color glow;
  final void Function(int position) onWordTap;
  final VoidCallback? onCopy;

  @override
  State<VerseView> createState() => _VerseViewState();
}

class _VerseViewState extends State<VerseView> {
  final _scroll = ScrollController();
  final _keys = <int, GlobalKey>{};

  GlobalKey _keyFor(int pos) => _keys.putIfAbsent(pos, GlobalKey.new);

  @override
  void didUpdateWidget(VerseView old) {
    super.didUpdateWidget(old);
    if (old.activeWord != widget.activeWord && widget.activeWord > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _follow());
    }
  }

  void _follow() {
    final ctx = _keys[widget.activeWord]?.currentContext;
    if (ctx == null || !_scroll.hasClients) return;
    if (_scroll.position.maxScrollExtent <= 0) return;
    Scrollable.ensureVisible(
      ctx,
      alignment: 0.38,
      duration: AppMotion.slow,
      curve: AppMotion.emphasized,
    );
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  WordState _stateOf(int pos) => pos < widget.activeWord
      ? WordState.past
      : pos == widget.activeWord
      ? WordState.active
      : WordState.upcoming;

  @override
  Widget build(BuildContext context) {
    final w = widget;
    return LayoutBuilder(
      builder: (context, box) => ShaderMask(
        // Soft top/bottom edges so text glides in and out of view.
        blendMode: BlendMode.dstIn,
        shaderCallback: (r) => const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0x00000000),
            Colors.white,
            Colors.white,
            Color(0x00000000),
          ],
          stops: [0, 0.1, 0.9, 1],
        ).createShader(r),
        child: SingleChildScrollView(
          controller: _scroll,
          // Auto-follow only; the wheel belongs to the volume.
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(
            horizontal: AppSpace.xl,
            vertical: box.maxHeight * 0.08,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight * 0.84),
            child: Center(
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: w.fontSize * 0.26,
                  children: [
                    for (final word in w.verse.words)
                      WordView(
                        key: _keyFor(word.position),
                        text: word.textFor(w.face),
                        meaning: word.meaning,
                        state: _stateOf(word.position),
                        progress: w.progress,
                        fontSize: w.fontSize,
                        face: w.face,
                        glow: w.glow,
                        onTap: () => w.onWordTap(word.position),
                      ),
                    VerseMarker(
                      number: w.verse.number,
                      size: w.fontSize * 1.05,
                      glow: w.glow,
                      onCopy: w.onCopy,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The verse-end ornament: an eight-pointed star holding the number.
/// Click to copy the verse to the clipboard.
class VerseMarker extends StatefulWidget {
  const VerseMarker({
    super.key,
    required this.number,
    required this.size,
    required this.glow,
    this.onCopy,
  });

  final int number;
  final double size;
  final Color glow;
  final VoidCallback? onCopy;

  @override
  State<VerseMarker> createState() => _VerseMarkerState();
}

class _VerseMarkerState extends State<VerseMarker> {
  bool _copied = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _trigger() {
    widget.onCopy?.call();
    setState(() => _copied = true);
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final l = context.l10n;
    return Tooltip(
      message: _copied ? l.verseCopied : l.copyVerse,
      child: MouseRegion(
        cursor: widget.onCopy != null
            ? SystemMouseCursors.click
            : MouseCursor.defer,
        child: GestureDetector(
          onTap: widget.onCopy != null ? _trigger : null,
          child: SizedBox.square(
            dimension: size,
            child: CustomPaint(
              painter: _StarPainter(
                widget.glow.withValues(alpha: _copied ? 0.95 : 0.55),
              ),
              child: Center(
                child: AnimatedSwitcher(
                  duration: AppMotion.fast,
                  child: _copied
                      ? Icon(
                          Icons.check_rounded,
                          key: const ValueKey('copied'),
                          size: size * 0.45,
                          color: widget.glow,
                        )
                      : Text(
                          arabicDigits(widget.number),
                          key: ValueKey(widget.number),
                          style:
                              AppTypography.arabicUi(
                                size * (widget.number > 99 ? 0.26 : 0.32),
                                weight: FontWeight.w600,
                              ).copyWith(
                                color: context.colors.textSecondary,
                                height: 1,
                              ),
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StarPainter extends CustomPainter {
  _StarPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide * 0.40;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = color;
    for (final rot in [0.0, math.pi / 4]) {
      final path = Path();
      for (var i = 0; i < 4; i++) {
        final a = rot + i * math.pi / 2 + math.pi / 4;
        final p = c + Offset(math.cos(a), math.sin(a)) * r;
        i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path..close(), paint);
    }
    canvas.drawCircle(c, r * 0.62, paint..strokeWidth = 0.8);
  }

  @override
  bool shouldRepaint(_StarPainter old) => old.color != color;
}
