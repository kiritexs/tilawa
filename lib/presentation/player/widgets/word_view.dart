import 'package:flutter/foundation.dart';

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/core/theme/app_typography.dart';
import 'package:tilawa/presentation/widgets/common/directed_tooltip.dart';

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
              // Drawn live, faded through the shadows' colour. Drawn once
              // into an image instead (2026-10-30), on Flutter 3.50 it saved
              // 1-5 points of GPU and held about 250 MB more memory in the
              // floating lyrics, a new texture per spoken word (2026-11-19,
              // documents/performance.md).
              : txt(
                  style.copyWith(
                    color: Colors.transparent,
                    shadows: [
                      Shadow(
                        color: glow.withValues(alpha: 0.85 * v * bloom),
                        blurRadius: fontSize * 0.75,
                      ),
                      Shadow(
                        color: glow.withValues(alpha: 0.45 * v * bloom),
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
        : DirectedTooltip(
            message: m,
            rtl: false,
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
