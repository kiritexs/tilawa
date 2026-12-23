import 'dart:async';

import 'package:flutter/foundation.dart';

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/core/theme/app_typography.dart';
import 'package:tilawa/domain/entities/quran.dart';
import 'package:tilawa/presentation/l10n/l10n.dart';
import 'package:tilawa/presentation/player/player_labels.dart';
import 'package:tilawa/presentation/player/widgets/word_view.dart';
import 'package:tilawa/presentation/widgets/common/quran_text.dart';
import 'package:tilawa/presentation/widgets/common/tappable.dart';
import 'package:tilawa/presentation/widgets/common/wheel_stop.dart';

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
    this.scrollable = false,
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

  /// The reader scrolls it (no timings: nothing follows the voice).
  final bool scrollable;

  @override
  State<VerseView> createState() => _VerseViewState();
}

class _VerseViewState extends State<VerseView> {
  final _scroll = ScrollController();
  final _keys = <int, GlobalKey>{};

  /// Whether the verse is taller than the view. Only then are the edges
  /// faded: the fade is a window-sized layer redrawn on every frame, and a
  /// verse that fits never reaches the faded bands (they cover the top and
  /// bottom 10%, the verse sits centred inside 84%).
  bool _overflows = false;
  final _view = GlobalKey();

  void _checkOverflow() {
    if (!mounted || !_scroll.hasClients) return;
    final o = _scroll.position.maxScrollExtent > 0;
    if (o != _overflows) setState(() => _overflows = o);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkOverflow();
      // Opened in the middle of a long verse (from the mini view, say).
      if (widget.activeWord > 0) _follow(at: Duration.zero);
    });
  }

  GlobalKey _keyFor(int pos) => _keys.putIfAbsent(pos, GlobalKey.new);

  @override
  void didUpdateWidget(VerseView old) {
    super.didUpdateWidget(old);
    if (old.activeWord != widget.activeWord && widget.activeWord > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _follow());
    }
  }

  void _follow({Duration at = AppMotion.slow}) {
    final ctx = _keys[widget.activeWord]?.currentContext;
    if (!mounted || ctx == null || !_scroll.hasClients) return;
    if (_scroll.position.maxScrollExtent <= 0) return;
    Scrollable.ensureVisible(
      ctx,
      alignment: 0.38,
      duration: at,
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

  /// A copy that only draws: no clicks, and screen readers read the main
  /// copy alone.
  Widget _faded(WordLayer layer, double opacity) => IgnorePointer(
    key: ValueKey(layer),
    child: ExcludeSemantics(
      child: Opacity(opacity: opacity, child: _words(layer)),
    ),
  );

  Widget _words(WordLayer layer) {
    final w = widget;
    final main = layer == WordLayer.main;
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: w.fontSize * 0.26,
      children: [
        for (final word in w.verse.words)
          ExcludeSemantics(
            child: WordView(
              key: main ? _keyFor(word.position) : ValueKey(word.position),
              text: word.textFor(w.face),
              meaning: main ? word.meaning : null,
              state: _stateOf(word.position),
              progress: w.progress,
              fontSize: w.fontSize,
              face: w.face,
              glow: w.glow,
              layer: layer,
              onTap: main ? () => w.onWordTap(word.position) : null,
            ),
          ),
        if (main)
          VerseMarker(
            number: w.verse.number,
            size: w.fontSize * 1.05,
            glow: w.glow,
            onCopy: w.onCopy,
          )
        else
          SizedBox.square(dimension: w.fontSize * 1.05),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final colors = context.colors;
    final states = {for (final word in w.verse.words) _stateOf(word.position)};
    return LayoutBuilder(
      builder: (context, box) {
        final view = _scrollView(box, colors, states);
        return !_overflows
            ? view
            : ShaderMask(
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
                child: view,
              );
      },
    );
  }

  /// Keyed, so turning the fade on or off moves it rather than rebuilds it.
  Widget _scrollView(
    BoxConstraints box,
    TilawaColors colors,
    Set<WordState> states,
  ) => NotificationListener<ScrollMetricsNotification>(
    key: _view,
    onNotification: (_) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _checkOverflow());
      return false;
    },
    child: WheelStop(
      // Past its end too, or the last notch would turn the volume.
      enabled: widget.scrollable && _overflows,
      child: SingleChildScrollView(
        controller: _scroll,
        // Auto-follow only; the wheel belongs to the volume. Without timings
        // nothing follows, so a long verse is the reader's to scroll.
        physics: widget.scrollable
            ? const ClampingScrollPhysics()
            : const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.symmetric(
          horizontal: AppSpace.xl,
          vertical: box.maxHeight * 0.08,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight * 0.84),
          child: Center(
            child: Directionality(
              textDirection: TextDirection.rtl,
              // Three identical layouts (the same constraints, the same
              // words): see WordLayer. Each faded copy is one layer.
              //
              // Screen readers get the verse as one text: word by word, they
              // heard only the word being recited, twice.
              child: Semantics(
                container: true,
                explicitChildNodes: true,
                label: [for (final word in widget.verse.words) word.textFor(widget.face)]
                    .join(' '),
                textDirection: TextDirection.rtl,
                child: Stack(
                  children: [
                    _words(WordLayer.main),
                    if (states.contains(WordState.past))
                      _faded(WordLayer.past, colors.wordPast.a),
                    if (states.contains(WordState.upcoming))
                      _faded(WordLayer.upcoming, colors.wordUpcoming.a),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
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
    final name = _copied ? l.verseCopied : l.copyVerse;
    return Tooltip(
      message: name,
      excludeFromSemantics: true,
      child: Tappable(
        onTap: widget.onCopy != null ? _trigger : null,
        label: name,
        builder: (context, look) => ExcludeSemantics(
          child: SizedBox.square(
            dimension: size,
            child: CustomPaint(
              painter: _StarPainter(
                widget.glow.withValues(
                  alpha: _copied || look.focus ? 0.95 : 0.55,
                ),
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
