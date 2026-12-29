import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/core/theme/app_typography.dart';
import 'package:tilawa/domain/entities/quran.dart';
import 'package:tilawa/presentation/player/providers/player_controller.dart';
import 'package:tilawa/presentation/providers/app_providers.dart';
import 'package:tilawa/presentation/settings/providers/settings_controller.dart';
import 'package:tilawa/presentation/widgets/common/directed_tooltip.dart';
import 'package:tilawa/presentation/widgets/common/wheel_stop.dart';

/// The chosen translation (or tafsir) source; null when none is chosen.
final translationSourceProvider = Provider<TranslationSource?>((ref) {
  final id = ref.watch(settingsProvider.select((s) => s.translationId));
  if (id == 0) return null;
  return ref
      .read(quranRepositoryProvider)
      .translationSources()
      .where((t) => t.id == id)
      .firstOrNull;
});

/// Named by what it translates: while the next one loads (or fails), a
/// provider keeps its last value, which belongs to the surah before.
final _loadedTranslationProvider =
    FutureProvider<({int source, int surah, Map<int, String> texts})?>((
      ref,
    ) async {
      final source = ref.watch(translationSourceProvider);
      final surah = ref.watch(playerProvider.select((p) => p.surah));
      // Asked again with each load: "Try again" after an outage brings the
      // meaning back too. The repository keeps what it has.
      ref.watch(playerProvider.select((p) => p.ready));
      if (source == null) return null;
      final texts = await ref
          .read(quranRepositoryProvider)
          .translation(source.id, surah);
      return (source: source.id, surah: surah, texts: texts);
    });

/// The chosen meaning for every verse of the current surah, by number;
/// empty until it is here.
final surahTranslationProvider = Provider<Map<int, String>>((ref) {
  final t = ref.watch(_loadedTranslationProvider).value;
  final source = ref.watch(translationSourceProvider);
  final surah = ref.watch(playerProvider.select((p) => p.surah));
  return t != null && t.source == source?.id && t.surah == surah
      ? t.texts
      : const {};
});

/// The meaning of the verse being recited, under the verse. Quietly absent
/// while loading or offline: the verse itself is what matters. Tap to expand
/// or collapse longer translations.
class TranslationLine extends ConsumerStatefulWidget {
  const TranslationLine({super.key, required this.verse});

  final int verse;

  @override
  ConsumerState<TranslationLine> createState() => _TranslationLineState();
}

class _TranslationLineState extends ConsumerState<TranslationLine> {
  bool _expanded = false;

  @override
  void didUpdateWidget(TranslationLine old) {
    super.didUpdateWidget(old);
    if (old.verse != widget.verse) {
      _expanded = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final source = ref.watch(translationSourceProvider);
    final text = ref.watch(surahTranslationProvider)[widget.verse];
    final show = source != null && text != null && text.isNotEmpty;
    final colors = context.colors;
    final style = source != null && source.rtl
        ? AppTypography.arabicUi(13.5, color: colors.textSecondary)
        : AppTypography.ui(12.5, color: colors.textSecondary);

    return AnimatedSize(
      duration: AppMotion.medium,
      curve: AppMotion.emphasized,
      alignment: Alignment.topCenter,
      child: !show
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.xl,
                AppSpace.xs,
                AppSpace.xl,
                AppSpace.sm,
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 320),
                switchInCurve: const Cubic(0.16, 1, 0.3, 1),
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: SlideTransition(
                    position:
                        Tween<Offset>(
                          begin: const Offset(0, 0.08),
                          end: Offset.zero,
                        ).animate(
                          CurvedAnimation(
                            parent: anim,
                            curve: const Cubic(0.16, 1, 0.3, 1),
                          ),
                        ),
                    child: child,
                  ),
                ),
                child: MouseRegion(
                  key: ValueKey('${widget.verse}:${source.id}:$_expanded'),
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    onTap: () => setState(() => _expanded = !_expanded),
                    child: DirectedTooltip(
                      message: _expanded ? '' : text,
                      rtl: source.rtl,
                      waitDuration: const Duration(milliseconds: 700),
                      child: _expanded
                          ? ConstrainedBox(
                              constraints: const BoxConstraints(maxHeight: 110),
                              child: WheelStop(
                                child: SingleChildScrollView(
                                  physics: const BouncingScrollPhysics(),
                                  child: Text(
                                    text,
                                    textAlign: TextAlign.center,
                                    textDirection: source.rtl
                                        ? TextDirection.rtl
                                        : TextDirection.ltr,
                                    style: style.copyWith(height: 1.45),
                                  ),
                                ),
                              ),
                            )
                          : Text(
                              text,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              textDirection: source.rtl
                                  ? TextDirection.rtl
                                  : TextDirection.ltr,
                              style: style.copyWith(height: 1.45),
                            ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
