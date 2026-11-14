import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/core/theme/app_typography.dart';
import 'package:tilawa/domain/entities/quran.dart';
import 'package:tilawa/domain/rules/search.dart';
import 'package:tilawa/presentation/player/player_labels.dart';
import 'package:tilawa/presentation/l10n/l10n.dart';
import 'package:tilawa/presentation/player/providers/player_controller.dart';
import 'package:tilawa/presentation/widgets/common/frosted_panel.dart';
import 'package:tilawa/presentation/widgets/common/pressable.dart';
import 'package:tilawa/presentation/widgets/common/search_field.dart';

/// All 114 surahs. Type a name (Latin or Arabic), a meaning or a number —
/// or a reference like `2:255` to jump straight to a verse. Enter accepts
/// the top result.
class SurahPickerPanel extends ConsumerStatefulWidget {
  const SurahPickerPanel({super.key, required this.onClose});
  final VoidCallback onClose;

  @override
  ConsumerState<SurahPickerPanel> createState() => _SurahPickerPanelState();
}

class _SurahPickerPanelState extends ConsumerState<SurahPickerPanel> {
  static const _rowHeight = 58.0;
  String _query = '';
  int _selectedIndex = -1;
  late final ScrollController _scroll = ScrollController(
    initialScrollOffset: ((ref.read(playerProvider).surah - 3) * _rowHeight)
        .clamp(0, 1e9),
  );

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToIndex(int i) {
    if (!_scroll.hasClients) return;
    final target = i * _rowHeight;
    final viewport = _scroll.position.viewportDimension;
    if (target < _scroll.offset) {
      _scroll.jumpTo(target);
    } else if (target + _rowHeight > _scroll.offset + viewport) {
      _scroll.jumpTo(target + _rowHeight - viewport);
    }
  }

  List<Surah> _filter(List<Surah> all) {
    final n = int.tryParse(_query.trim());
    return [
      for (final s in all)
        if (s.number == n ||
            matchesSearch(_query, [
              s.nameSimple,
              s.translatedName,
              s.nameArabic,
            ]))
          s,
    ];
  }

  void _pick(Surah s) {
    ref.read(playerProvider.notifier).selectSurah(s.number);
    widget.onClose();
  }

  void _jump(int surah, int verse) {
    ref.read(playerProvider.notifier).jumpTo(surah, verse);
    widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final p = ref.watch(playerProvider.select((s) => (s.chapters, s.surah)));
    final ref_ = parseVerseRef(_query);
    final target = ref_ != null && p.$1.length >= ref_.$1
        ? p.$1[ref_.$1 - 1]
        : null;
    final jump = target != null && ref_!.$2 <= target.versesCount
        ? (surah: target, verse: ref_.$2)
        : null;
    final list = jump == null ? _filter(p.$1) : const <Surah>[];

    return FrostedPanel(
      title: l.surahsTitle,
      onClose: widget.onClose,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.lg,
              AppSpace.xs,
              AppSpace.lg,
              AppSpace.sm,
            ),
            child: SearchField(
              hint: l.surahsSearchHint,
              onChanged: (v) {
                setState(() {
                  _query = v;
                  _selectedIndex = -1;
                });
                if (_scroll.hasClients) _scroll.jumpTo(0);
              },
              onArrowDown: () {
                if (list.isNotEmpty) {
                  setState(() {
                    if (_selectedIndex == -1) {
                      _selectedIndex = 0;
                    } else if (_selectedIndex < list.length - 1) {
                      _selectedIndex++;
                    }
                  });
                  _scrollToIndex(_selectedIndex);
                }
              },
              onArrowUp: () {
                if (list.isNotEmpty) {
                  setState(() {
                    if (_selectedIndex == -1) {
                      _selectedIndex = list.length - 1;
                    } else if (_selectedIndex > 0) {
                      _selectedIndex--;
                    }
                  });
                  _scrollToIndex(_selectedIndex);
                }
              },
              onSubmit: () {
                if (jump != null) {
                  _jump(jump.surah.number, jump.verse);
                } else if (list.isNotEmpty) {
                  final idx =
                      _selectedIndex >= 0 && _selectedIndex < list.length
                      ? _selectedIndex
                      : 0;
                  _pick(list[idx]);
                }
              },
            ),
          ),
          if (jump != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.sm),
              child: Pressable(
                selected: true,
                onTap: () => _jump(jump.surah.number, jump.verse),
                child: Row(
                  children: [
                    Icon(
                      Icons.subdirectory_arrow_right_rounded,
                      size: 18,
                      color: context.colors.accent,
                    ),
                    const SizedBox(width: AppSpace.md),
                    Expanded(
                      child: Text(
                        l.surahsGoTo(jump.surah.nameSimple, jump.verse),
                        style: AppTypography.ui(13.5, weight: FontWeight.w700),
                      ),
                    ),
                    Text(
                      'Enter',
                      style: AppTypography.ui(
                        11,
                        color: context.colors.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: list.isEmpty && jump == null
                ? Center(
                    child: Text(
                      ref_ != null
                          ? l.surahsFewerVerses
                          : l.surahsNoMatch(_query),
                      style: AppTypography.ui(
                        12.5,
                        color: context.colors.textTertiary,
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(
                      AppSpace.sm,
                      0,
                      AppSpace.sm,
                      AppSpace.md,
                    ),
                    itemExtent: _rowHeight,
                    itemCount: list.length,
                    itemBuilder: (_, i) => _SurahRow(
                      surah: list[i],
                      current: list[i].number == p.$2,
                      highlighted: i == _selectedIndex,
                      onTap: () => _pick(list[i]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _SurahRow extends StatelessWidget {
  const _SurahRow({
    required this.surah,
    required this.current,
    this.highlighted = false,
    required this.onTap,
  });

  final Surah surah;
  final bool current;
  final bool highlighted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final glow = context.colors.glowFor(SurahPalette.forSurah(surah.number));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Pressable(
        onTap: onTap,
        selected: current,
        highlighted: highlighted,
        child: Row(
          children: [
            Transform.rotate(
              angle: 0.785398, // 45°: a small diamond, like a mushaf marker
              child: Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: current ? glow : context.colors.stroke,
                    width: 1.2,
                  ),
                ),
                child: Transform.rotate(
                  angle: -0.785398,
                  child: Text(
                    '${surah.number}',
                    style: AppTypography.ui(
                      10.5,
                      weight: FontWeight.w700,
                      color: current ? glow : context.colors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpace.md + 2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    surah.nameSimple,
                    style: AppTypography.ui(13.5, weight: FontWeight.w700),
                  ),
                  Text(
                    '${surahSubtitle(context.l10n, surah)} · ${context.l10n.versesCount(surah.versesCount)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.ui(
                      11,
                      color: context.colors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
            if (current)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: AppSpace.sm),
                child: Icon(Icons.graphic_eq_rounded, size: 16, color: glow),
              ),
            Text(
              surah.nameArabic,
              textDirection: TextDirection.rtl,
              style: AppTypography.arabicUi(
                16,
                weight: FontWeight.w600,
              ).copyWith(color: current ? glow : context.colors.textPrimary),
            ),
          ],
        ),
      ),
    );
  }
}
