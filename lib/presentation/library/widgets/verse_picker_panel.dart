import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/core/theme/app_typography.dart';
import 'package:tilawa/domain/rules/arabic_text.dart';
import 'package:tilawa/presentation/l10n/l10n.dart';
import 'package:tilawa/presentation/player/providers/player_controller.dart';
import 'package:tilawa/presentation/widgets/common/frosted_panel.dart';
import 'package:tilawa/presentation/widgets/common/pressable.dart';
import 'package:tilawa/presentation/library/widgets/picker_parts.dart';
import 'package:tilawa/presentation/player/player_labels.dart';

/// Jump inside the current surah: type a number and press Enter, or click
/// one in the grid. Typing narrows the grid to numbers that start with it.
class VersePickerPanel extends ConsumerStatefulWidget {
  const VersePickerPanel({super.key, required this.onClose});
  final VoidCallback onClose;

  @override
  ConsumerState<VersePickerPanel> createState() => _VersePickerPanelState();
}

class _VersePickerPanelState extends ConsumerState<VersePickerPanel> {
  static const _cell = 50.0;
  static const _rowExtent = 44.0;
  static const _gap = 4.0;
  String _query = '';
  ScrollController? _scroll;

  @override
  void dispose() {
    _scroll?.dispose();
    super.dispose();
  }

  void _go(int verse) {
    final surah = ref.read(playerProvider).surah;
    ref.read(playerProvider.notifier).jumpTo(surah, verse);
    widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    final p = ref.watch(
      playerProvider.select(
        (s) => (s.surahInfo, s.verseNumber, s.surah, s.verses?.length),
      ),
    );
    final l = context.l10n;
    // Without the surah list, the surah's own text says how many.
    final count = p.$1?.versesCount ?? p.$4 ?? 0;
    final glow = context.colors.glowFor(SurahPalette.forSurah(p.$3));
    // In any digits: an Arabic keyboard types ٢٥٥ for 255.
    final q = westernDigits(_query.trim());
    final verses = [
      for (var v = 1; v <= count; v++)
        if (q.isEmpty || '$v'.startsWith(q)) v,
    ];
    final typed = int.tryParse(q);
    final valid = typed != null && typed >= 1 && typed <= count;

    return FrostedPanel(
      title: p.$1 == null
          ? l.versesTitle
          : l.versesTitleNamed(surahName(l, p.$1!)),
      onClose: widget.onClose,
      child: Column(
        children: [
          PickerSearch(
            hint: l.versesSearchHint(count),
            keyboardType: TextInputType.number,
            onChanged: (v) {
              setState(() => _query = v);
              final scroll = _scroll;
              if (scroll != null && scroll.hasClients) scroll.jumpTo(0);
            },
            onSubmit: () => valid
                ? _go(typed)
                : (verses.length == 1 ? _go(verses.first) : null),
          ),
          Expanded(
            child: count > 0 && verses.isEmpty
                ? PickerMessage(l.surahsFewerVerses)
                : LayoutBuilder(
                    builder: (context, box) {
                      final cols = ((box.maxWidth - 2 * AppSpace.md) / _cell)
                          .floor()
                          .clamp(1, 99);
                      _scroll ??= ScrollController(
                        initialScrollOffset:
                            (((p.$2 - 1) ~/ cols - 2) * (_rowExtent + _gap))
                                .clamp(0, 1e9),
                      );
                      return GridView.builder(
                        controller: _scroll,
                        padding: const EdgeInsets.fromLTRB(
                          AppSpace.md,
                          0,
                          AppSpace.md,
                          AppSpace.md,
                        ),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: cols,
                          mainAxisExtent: _rowExtent,
                          crossAxisSpacing: _gap,
                          mainAxisSpacing: _gap,
                        ),
                        itemCount: verses.length,
                        itemBuilder: (_, i) {
                          final v = verses[i];
                          final current = v == p.$2;
                          return Pressable(
                            selected: current,
                            radius: AppRadius.sm,
                            padding: EdgeInsets.zero,
                            onTap: () => _go(v),
                            child: Center(
                              child: Text(
                                '$v',
                                style: AppTypography.ui(
                                  13,
                                  weight: current
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                  color: current
                                      ? glow
                                      : context.colors.textSecondary,
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
