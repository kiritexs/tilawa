import 'package:flutter/foundation.dart';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/core/theme/app_typography.dart';

enum WordState { upcoming, active, past }

/// Glyph halos for text drawn over other apps (the floating lyrics), so
/// words stay readable with a see-through plate. Absent elsewhere.
class WordOutline extends InheritedWidget {
  const WordOutline({super.key, required this.shadows, required super.child});

  final List<Shadow> shadows;

  static List<Shadow> of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<WordOutline>()?.shadows ??
      const [];

  @override
  bool updateShouldNotify(WordOutline old) => old.shadows != shadows;
}

/// Which copy of the verse a [WordView] belongs to (see `VerseView`).
///
/// Faded words are drawn as solid ink in a layer faded as a whole: the
/// font's connecting strokes overlap, and see-through ink would show each
/// overlap as a brighter dot. One layer per word did that at a cost: about
/// 60 drawing passes a frame on an integrated GPU (2026-10-30). So the verse
/// is laid out three times, identically, and the faded words are drawn by
/// two copies, each faded once: [past] draws the recited words, [upcoming]
/// the ones to come. [main] draws the rest (bloom, outline, the spoken
/// word) and takes the clicks.
enum WordLayer { main, past, upcoming }

/// One word of the verse. The spoken word fills with light right-to-left
/// as the reciter voices it, lifts slightly, and blooms with the surah's
/// glow; the bloom fades out as the voice moves on.
class WordView extends StatelessWidget {
  const WordView({
    super.key,
    required this.text,
    required this.state,
    required this.progress,
    required this.fontSize,
    required this.face,
    required this.glow,
    this.layer = WordLayer.main,
    this.meaning,
    this.onTap,
  });

  /// Already in [face]'s encoding (`Word.textFor`).
  final String text;
  final WordState state;

  /// 0..1 through the word; only read while [state] is active.
  final ValueListenable<double> progress;
  final double fontSize;
  final QuranFace face;
  final Color glow;
  final WordLayer layer;
  final String? meaning;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final active = state == WordState.active;
    final style = AppTypography.quran(
      fontSize,
      face,
    ).copyWith(shadows: const []);
    Widget txt(TextStyle st) => Text(text, style: st);
    // Takes the word's place without drawing anything.
    Widget hidden() => Opacity(opacity: 0, child: txt(style));

    if (layer != WordLayer.main) {
      final past = layer == WordLayer.past;
      final mine = state == (past ? WordState.past : WordState.upcoming);
      final ink = (past ? colors.wordPast : colors.wordUpcoming).withValues(
        alpha: 1,
      );
      // The same lift as the main copy, so a word settles in place.
      return _lift(active, mine ? txt(style.copyWith(color: ink)) : hidden());
    }

    // A halo reads as light on a dark page; on paper it is only a tint.
    final bloom = colors.brightness == Brightness.dark ? 1.0 : 0.55;
    // The outline is its own layer below the glyphs: inherited shadows on
    // the swept word would be tinted by its gradient mask.
    final outline = WordOutline.of(context);

    // Room around the word for marks drawn outside its box, like a pause
    // sign above its end: the sweep's mask covers only the box it's given,
    // and ink outside it kept the full colour, a lit sign over a dim word.
    final room = fontSize * 0.7;
    final body = active
        // Sized by the word; the sweep spreads past it into the room. Its
        // own layer, so the rest of the verse isn't repainted with it.
        ? Stack(
            clipBehavior: Clip.none,
            children: [
              hidden(),
              Positioned(
                left: -room,
                top: -room,
                right: -room,
                bottom: -room,
                child: RepaintBoundary(
                  child: ValueListenableBuilder<double>(
                    valueListenable: progress,
                    builder: (_, p, child) => ShaderMask(
                      blendMode: BlendMode.srcIn,
                      // Spans the word itself; the room on either side
                      // takes the colour at that end.
                      shaderCallback: (r) => LinearGradient(
                        begin: Alignment.centerRight, // read right to left
                        end: Alignment.centerLeft,
                        colors: [
                          colors.wordActive,
                          colors.wordActive,
                          colors.wordUpcoming,
                          colors.wordUpcoming,
                        ],
                        stops: [0, p, math.min(1, p + 0.18), 1],
                      ).createShader(r.deflate(room)),
                      child: child,
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(room),
                      child: Text(
                        text,
                        style: style.copyWith(color: colors.wordActive),
                        softWrap: false,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          )
        // Drawn by the past or upcoming copy.
        : hidden();

    Widget word = Stack(
      alignment: Alignment.center,
      children: [
        // The bloom: transparent glyphs that only cast their shadow.
        TweenAnimationBuilder<double>(
          tween: Tween(end: active ? 1 : 0),
          duration: active ? AppMotion.medium : AppMotion.slow,
          curve: Curves.easeOut,
          builder: (_, v, _) => v < 0.01
              ? const SizedBox.shrink()
              : _Bloom(
                  text: text,
                  opacity: v,
                  style: style.copyWith(
                    color: Colors.transparent,
                    shadows: [
                      Shadow(
                        color: glow.withValues(alpha: 0.85 * bloom),
                        blurRadius: fontSize * 0.75,
                      ),
                      Shadow(
                        color: glow.withValues(alpha: 0.45 * bloom),
                        blurRadius: fontSize * 0.22,
                      ),
                    ],
                  ),
                ),
        ),
        if (outline.isNotEmpty)
          txt(style.copyWith(color: Colors.transparent, shadows: outline)),
        body,
      ],
    );

    word = MouseRegion(
      cursor: onTap == null ? MouseCursor.defer : SystemMouseCursors.click,
      child: GestureDetector(onTap: onTap, child: _lift(active, word)),
    );
    final m = meaning;
    return m == null || m.isEmpty
        ? word
        : Tooltip(
            message: m,
            waitDuration: const Duration(milliseconds: 450),
            child: word,
          );
  }

  /// The spoken word rises and grows a little.
  static Widget _lift(bool active, Widget child) => AnimatedSlide(
    offset: Offset(0, active ? -0.035 : 0),
    duration: AppMotion.medium,
    curve: AppMotion.emphasized,
    child: AnimatedScale(
      scale: active ? 1.07 : 1,
      duration: AppMotion.medium,
      curve: Curves.easeOutBack,
      child: child,
    ),
  );
}

/// The bloom behind the spoken word: [style]'s shadows, drawn once into an
/// image and then only faded ([opacity]). The renderer (Impeller) has no
/// cache: it blurred the glyphs again on every frame, two large blurs per
/// glowing word, which on an integrated GPU cost more than all the rest of
/// the verse. A blur is soft, so the image's scaling doesn't show.
class _Bloom extends LeafRenderObjectWidget {
  const _Bloom({
    required this.text,
    required this.style,
    required this.opacity,
  });

  final String text;
  final TextStyle style;
  final double opacity;

  @override
  _RenderBloom createRenderObject(BuildContext context) => _RenderBloom(
    painter: _painterFor(context),
    blur: _blurOf(style),
    pixelRatio: MediaQuery.devicePixelRatioOf(context),
    opacity: opacity,
  );

  @override
  void updateRenderObject(BuildContext context, _RenderBloom bloom) => bloom
    ..update(
      painter: _painterFor(context),
      blur: _blurOf(style),
      pixelRatio: MediaQuery.devicePixelRatioOf(context),
    )
    ..opacity = opacity;

  /// Laid out as [Text] would lay out the word.
  TextPainter _painterFor(BuildContext context) => TextPainter(
    text: TextSpan(
      text: text,
      style: DefaultTextStyle.of(context).style.merge(style),
    ),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
  );

  static double _blurOf(TextStyle style) => (style.shadows ?? const <Shadow>[])
      .fold(0.0, (m, s) => math.max(m, s.blurRadius + s.offset.distance));
}

class _RenderBloom extends RenderBox {
  _RenderBloom({
    required this._painter,
    required this._blur,
    required this._pixelRatio,
    required this._opacity,
  });

  TextPainter _painter;
  double _blur;
  double _pixelRatio;
  ui.Image? _image;

  double get opacity => _opacity;
  double _opacity;
  set opacity(double v) {
    if (v == _opacity) return;
    _opacity = v;
    markNeedsPaint();
  }

  void update({
    required TextPainter painter,
    required double blur,
    required double pixelRatio,
  }) {
    final same =
        painter.text == _painter.text &&
        painter.textDirection == _painter.textDirection &&
        painter.textScaler == _painter.textScaler &&
        blur == _blur &&
        pixelRatio == _pixelRatio;
    if (same) {
      painter.dispose();
      return;
    }
    _painter.dispose();
    _painter = painter;
    _blur = blur;
    _pixelRatio = pixelRatio;
    _dropImage();
    markNeedsLayout();
  }

  /// Room for the shadows around the glyphs: a blur reaches about twice
  /// its radius.
  double get _pad => _blur * 2 + 2;

  @override
  void performLayout() {
    _painter.layout(maxWidth: constraints.maxWidth);
    size = constraints.constrain(_painter.size);
  }

  ui.Image _draw() {
    final pad = _pad;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(_pixelRatio);
    _painter.paint(canvas, Offset(pad, pad));
    final picture = recorder.endRecording();
    final image = picture.toImageSync(
      ((_painter.width + pad * 2) * _pixelRatio).ceil(),
      ((_painter.height + pad * 2) * _pixelRatio).ceil(),
    );
    picture.dispose();
    return image;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final image = _image ??= _draw();
    final pad = _pad;
    context.canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      Rect.fromLTWH(
        offset.dx - pad,
        offset.dy - pad,
        image.width / _pixelRatio,
        image.height / _pixelRatio,
      ),
      Paint()
        ..color = Color.fromRGBO(0, 0, 0, _opacity)
        ..filterQuality = FilterQuality.low,
    );
  }

  void _dropImage() {
    _image?.dispose();
    _image = null;
  }

  @override
  void dispose() {
    _dropImage();
    _painter.dispose();
    super.dispose();
  }
}
