import 'package:flutter/foundation.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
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
  final String? meaning;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final active = state == WordState.active;
    // A halo reads as light on a dark page; on paper it is only a tint.
    final bloom = colors.brightness == Brightness.dark ? 1.0 : 0.55;
    // The outline is its own layer below the glyphs: inherited shadows on
    // the swept word would be tinted by its gradient mask.
    final outline = WordOutline.of(context);
    final style = AppTypography.quran(
      fontSize,
      face,
    ).copyWith(shadows: const []);
    Widget txt(TextStyle st) => Text(text, style: st);

    final body = active
        // The sweep changes on every update: its own layer, so the rest of
        // the verse isn't repainted with it.
        ? RepaintBoundary(
            child: ValueListenableBuilder<double>(
              valueListenable: progress,
              builder: (_, p, child) => ShaderMask(
                blendMode: BlendMode.srcIn,
                shaderCallback: (r) => LinearGradient(
                  begin: Alignment.centerRight, // Arabic reads right to left
                  end: Alignment.centerLeft,
                  colors: [
                    colors.wordActive,
                    colors.wordActive,
                    colors.wordUpcoming,
                    colors.wordUpcoming,
                  ],
                  stops: [0, p, math.min(1, p + 0.18), 1],
                ).createShader(r),
                child: child,
              ),
              child: txt(style.copyWith(color: colors.wordActive)),
            ),
          )
        : TweenAnimationBuilder<Color?>(
            tween: ColorTween(
              end: state == WordState.past
                  ? colors.wordPast
                  : colors.wordUpcoming,
            ),
            duration: AppMotion.medium,
            // Solid ink faded as one layer: the font's connecting strokes
            // overlap, and see-through ink would show each overlap as a
            // brighter dot.
            builder: (_, c, _) => Opacity(
              opacity: c?.a ?? 1,
              child: txt(style.copyWith(color: c?.withValues(alpha: 1))),
            ),
          );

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

    word = AnimatedSlide(
      offset: Offset(0, active ? -0.035 : 0),
      duration: AppMotion.medium,
      curve: AppMotion.emphasized,
      child: AnimatedScale(
        scale: active ? 1.07 : 1,
        duration: AppMotion.medium,
        curve: Curves.easeOutBack,
        child: word,
      ),
    );

    word = MouseRegion(
      cursor: onTap == null ? MouseCursor.defer : SystemMouseCursors.click,
      child: GestureDetector(onTap: onTap, child: word),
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
}
