import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/core/theme/app_typography.dart';
import 'package:tilawa/domain/entities/quran.dart';
import 'package:tilawa/domain/rules/arabic_text.dart';
import 'package:tilawa/domain/rules/timeline.dart';
import 'package:tilawa/presentation/player/providers/player_actions.dart';
import 'package:tilawa/presentation/player/providers/player_controller.dart';
import 'package:tilawa/presentation/player/providers/player_state.dart';
import 'package:tilawa/presentation/player/widgets/playback_time.dart';
import 'package:tilawa/presentation/player/widgets/hifz_panel.dart';
import 'package:tilawa/presentation/player/widgets/stage_states.dart';
import 'package:tilawa/presentation/player/widgets/translation_line.dart';
import 'package:tilawa/presentation/player/widgets/verse_view.dart';
import 'package:tilawa/presentation/settings/providers/settings_controller.dart';

/// The verse being recited, and nothing else. Reads the frame clock,
/// asks the timeline rule where the reciter is, and only rebuilds the
/// verse when the spoken word changes; the sweep inside a word is driven
/// by a separate per-frame listenable.
class VerseStage extends ConsumerStatefulWidget {
  const VerseStage({
    super.key,
    required this.fontSize,
    this.showTranslation = true,
  });

  final double fontSize;

  /// The chosen translation under the verse (not in the mini view or the
  /// floating lyrics, where there is room for the verse only).
  final bool showTranslation;

  @override
  ConsumerState<VerseStage> createState() => _VerseStageState();
}

class _VerseStageState extends ConsumerState<VerseStage> {
  final _pos = ValueNotifier<TimelinePosition?>(null);

  /// Through the word being said. A new one for each verse: the verse
  /// before is still dissolving, its last word lit, when the next starts
  /// from nothing.
  var _progress = ValueNotifier<double>(0);
  ValueListenable<int>? _time;

  void _locate() {
    final p = ref.read(playerProvider);
    final rec = p.recitation;
    if (!p.ready || rec == null) {
      _pos.value = null;
      return;
    }
    if (p.followingManually) {
      // No trustworthy timeline: show the listener's verse, fully lit.
      final at = TimelinePosition(
        verseIndex: p.verseIndex,
        wordPosition: 1 << 20,
        wordProgress: 1,
        inIntro: false,
      );
      if (_pos.value == null || !_pos.value!.sameWord(at)) _pos.value = at;
      return;
    }
    final at = locate(
      rec,
      ref.read(playerProvider.notifier).clock.ms,
      hasBasmala: opensWithBasmala(p.surah),
    );
    final cur = _pos.value;
    if (cur != null && cur.verseIndex != at.verseIndex) {
      _progress = ValueNotifier(at.wordProgress);
    }
    if (cur == null || !cur.sameWord(at)) _pos.value = at;
    _progress.value = at.wordProgress;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final t = PlaybackTime.of(context);
    if (t != _time) {
      _time?.removeListener(_locate);
      _time = t..addListener(_locate);
    }
  }

  @override
  void dispose() {
    _time?.removeListener(_locate);
    _pos.dispose();
    _progress.dispose();
    super.dispose();
  }

  void _copyVerse(Verse verse, int surah) {
    final player = ref.read(playerProvider);
    final surahName = player.surahInfo?.nameArabic ?? '$surah';
    final translation = ref.read(surahTranslationProvider)[verse.number];
    final text = formatVerseForCopy(
      surahName: surahName,
      verseNumber: verse.number,
      words: verse.words.map((w) => w.text),
      translation: translation,
    );
    Clipboard.setData(ClipboardData(text: text));
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(playerProvider, (_, _) => _locate());
    final p = ref.watch(
      playerProvider.select(
        (s) =>
            (s.ready, s.problem, s.surah, s.reciterId, s.surahInfo?.nameArabic),
      ),
    );
    final showMeaning = ref.watch(
      settingsProvider.select((s) => s.showMeaning),
    );
    final face = QuranFace.byId(
      ref.watch(settingsProvider.select((s) => s.quranFont)),
    );
    final glow = context.colors.glowFor(SurahPalette.forSurah(p.$3));

    if (p.$2 != null) {
      return StageProblem(
        problem: p.$2!,
        onRetry: p.$2 == PlayerProblem.missing
            ? () {
                // The floating lyrics have no panels.
                ref.read(overlayProvider.notifier).close();
                ref.read(panelProvider.notifier).open(PlayerPanel.reciters);
              }
            : ref.read(playerProvider.notifier).retry,
      );
    }
    if (!p.$1) return StageLoading(name: p.$5);
    final untimed = ref.watch(
      playerProvider.select((s) => s.followingManually),
    );
    final showText = ref.watch(
      settingsProvider.select((s) => s.showUntimedText),
    );
    if (untimed && !showText) return const AudioOnlyView();

    return ValueListenableBuilder<TimelinePosition?>(
      valueListenable: _pos,
      builder: (context, pos, _) {
        final player = ref.read(playerProvider);
        if (pos == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _locate());
          return const SizedBox.expand();
        }
        final timings = player.recitation!.timings;
        final verses = player.verses!;
        final number = timings.isEmpty
            ? pos.verseIndex + 1
            : timings[pos.verseIndex.clamp(0, timings.length - 1)].verseNumber;
        final vi = (number - 1).clamp(0, verses.length - 1);
        final verse = verses[vi];

        final Widget body = pos.inIntro
            ? BasmalaCard(
                key: const ValueKey('intro'),
                fontSize: widget.fontSize,
                glow: glow,
                face: face,
              )
            : VerseView(
                key: ValueKey('${p.$3}:${p.$4}:${verse.number}'),
                verse: verse,
                activeWord: pos.wordPosition,
                progress: _progress,
                fontSize: widget.fontSize,
                face: face,
                glow: glow,
                scrollable: untimed,
                onWordTap: (w) => ref
                    .read(playerProvider.notifier)
                    .seekToWord(pos.verseIndex, w),
                onCopy: () => _copyVerse(verse, p.$3),
              );

        final meaning = showMeaning && !pos.inIntro
            ? verse.words
                  .where((w) => w.position == pos.wordPosition)
                  .firstOrNull
                  ?.meaning
            : null;

        return Column(
          children: [
            const UntimedTextBar(),
            const HifzStatusBar(),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 700),
                switchInCurve: AppMotion.emphasized,
                switchOutCurve: Curves.easeIn,
                transitionBuilder: MediaQuery.disableAnimationsOf(context)
                    ? AnimatedSwitcher.defaultTransitionBuilder
                    : (child, anim) => _verseTransition(child, anim, body.key),
                layoutBuilder: (cur, prev) => Stack(
                  alignment: Alignment.center,
                  fit: StackFit.expand,
                  children: [...prev, ?cur],
                ),
                child: body,
              ),
            ),
            AnimatedSize(
              duration: AppMotion.medium,
              curve: AppMotion.emphasized,
              child: !showMeaning
                  ? const SizedBox(width: double.infinity)
                  : SizedBox(
                      height: 8 + MediaQuery.textScalerOf(context).scale(20),
                      child: AnimatedSwitcher(
                        duration: AppMotion.medium,
                        child: Text(
                          meaning ?? '',
                          key: ValueKey(meaning),
                          textDirection: TextDirection.ltr, // English
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.ui(
                            13,
                            color: context.colors.textSecondary,
                          ).copyWith(fontStyle: FontStyle.italic),
                        ),
                      ),
                    ),
            ),
            if (widget.showTranslation && !pos.inIntro)
              TranslationLine(verse: verse.number),
          ],
        );
      },
    );
  }
}

/// New verse rises out of a blur; the old one drifts up and dissolves.
Widget _verseTransition(
  Widget child,
  Animation<double> anim,
  Key? incomingKey,
) {
  final incoming = child.key == incomingKey;
  final slide = Tween<Offset>(
    begin: Offset(0, incoming ? 0.08 : -0.08),
    end: Offset.zero,
  );
  return FadeTransition(
    opacity: anim,
    child: SlideTransition(
      position: anim.drive(slide),
      child: AnimatedBuilder(
        animation: anim,
        child: child,
        builder: (_, c) {
          final sigma = (1 - anim.value) * 9;
          return sigma < 0.05
              ? c!
              : ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
                  child: c,
                );
        },
      ),
    ),
  );
}
