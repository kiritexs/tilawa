import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/core/theme/app_typography.dart';
import 'package:tilawa/domain/entities/quran.dart';
import 'package:tilawa/domain/entities/recitation.dart';
import 'package:tilawa/domain/rules/search.dart';
import 'package:tilawa/presentation/l10n/l10n.dart';
import 'package:tilawa/presentation/library/widgets/reciter_avatar.dart';
import 'package:tilawa/presentation/player/player_labels.dart';
import 'package:tilawa/presentation/player/providers/player_controller.dart';
import 'package:tilawa/presentation/widgets/common/frosted_panel.dart';
import 'package:tilawa/presentation/widgets/common/pressable.dart';
import 'package:tilawa/presentation/widgets/common/search_field.dart';

/// Choose a voice — search in English or Arabic. Grouped by how precisely
/// the light can follow each reciter. Switching keeps your place.
class ReciterPickerPanel extends ConsumerStatefulWidget {
  const ReciterPickerPanel({super.key, required this.onClose});
  final VoidCallback onClose;

  @override
  ConsumerState<ReciterPickerPanel> createState() => _ReciterPickerPanelState();
}

class _ReciterPickerPanelState extends ConsumerState<ReciterPickerPanel> {
  String _query = '';
  int _selectedIndex = -1;
  late final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  final _keys = <int, GlobalKey>{};

  GlobalKey _keyFor(int id) => _keys.putIfAbsent(id, GlobalKey.new);

  /// Keeps the keyboard-highlighted row on screen, scrolling only when it
  /// reaches an edge ([down] = moving down the list). A row far off screen
  /// isn't built yet (the list is lazy): jump near it first, then align.
  void _scrollToSelected(
    List<Object> rows,
    Reciter target, {
    required bool down,
    bool retried = false,
  }) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      final ctx = _keys[target.id]?.currentContext;
      if (ctx == null) {
        final i = rows.indexOf(target);
        if (i < 0 || retried) return;
        final pos = _scroll.position;
        _scroll.jumpTo(
          (pos.maxScrollExtent * i / rows.length).clamp(0, pos.maxScrollExtent),
        );
        return _scrollToSelected(rows, target, down: down, retried: true);
      }
      Scrollable.ensureVisible(
        ctx,
        duration: AppMotion.fast,
        curve: AppMotion.emphasized,
        alignmentPolicy: down
            ? ScrollPositionAlignmentPolicy.keepVisibleAtEnd
            : ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      );
    });
  }

  void _pick(Reciter r) {
    ref.read(playerProvider.notifier).selectReciter(r.id);
    widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    final player = ref.read(playerProvider.notifier);
    final l = context.l10n;
    final p = ref.watch(playerProvider.select((s) => (s.reciterId, s.surah)));
    final glow = context.colors.glowFor(SurahPalette.forSurah(p.$2));
    final found = [
      for (final r in player.reciters)
        if (matchesSearch(_query, [r.name, r.arabicName, r.style ?? ''])) r,
    ];

    // Flatten into headers + rows so the list stays lazily built.
    final rows = <Object>[];
    for (final q in SyncQuality.values) {
      final group = found.where((r) => r.sync == q).toList();
      if (group.isEmpty) continue;
      rows
        ..add(q)
        ..addAll(group);
    }

    // Visible reciters in display order.
    final visible = [
      for (final r in rows)
        if (r is Reciter) r,
    ];

    return FrostedPanel(
      title: l.recitersTitle,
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
              hint: l.recitersSearchHint(player.reciters.length),
              onChanged: (v) {
                setState(() {
                  _query = v;
                  _selectedIndex = -1;
                });
                if (_scroll.hasClients) _scroll.jumpTo(0);
              },
              onArrowDown: () {
                if (visible.isNotEmpty) {
                  setState(() {
                    if (_selectedIndex == -1) {
                      _selectedIndex = 0;
                    } else if (_selectedIndex < visible.length - 1) {
                      _selectedIndex++;
                    }
                  });
                  _scrollToSelected(rows, visible[_selectedIndex], down: true);
                }
              },
              onArrowUp: () {
                if (visible.isNotEmpty) {
                  setState(() {
                    if (_selectedIndex == -1) {
                      _selectedIndex = visible.length - 1;
                    } else if (_selectedIndex > 0) {
                      _selectedIndex--;
                    }
                  });
                  _scrollToSelected(rows, visible[_selectedIndex], down: false);
                }
              },
              onSubmit: () {
                if (visible.isNotEmpty) {
                  final idx =
                      _selectedIndex >= 0 && _selectedIndex < visible.length
                      ? _selectedIndex
                      : 0;
                  _pick(visible[idx]);
                }
              },
            ),
          ),
          Expanded(
            child: rows.isEmpty
                ? Center(
                    child: Text(
                      l.recitersNoMatch(_query),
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
                    itemCount: rows.length,
                    itemBuilder: (_, i) => switch (rows[i]) {
                      final SyncQuality q => _GroupHeader(q),
                      final Reciter r => _ReciterRow(
                        key: _keyFor(r.id),
                        reciter: r,
                        selected: r.id == p.$1,
                        highlighted:
                            _selectedIndex >= 0 &&
                            _selectedIndex < visible.length &&
                            r == visible[_selectedIndex],
                        glow: glow,
                        onTap: () => _pick(r),
                      ),
                      _ => const SizedBox.shrink(),
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader(this.quality);
  final SyncQuality quality;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.md,
        AppSpace.md,
        AppSpace.md,
        AppSpace.xs,
      ),
      child: Tooltip(
        message: syncHelp(l, quality),
        child: Row(
          children: [
            Icon(
              syncIcon(quality),
              size: 13,
              color: context.colors.textTertiary,
            ),
            const SizedBox(width: 6),
            Text(
              syncGroupTitle(l, quality).toUpperCase(),
              style: AppTypography.overline(context.colors.textTertiary),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReciterRow extends StatelessWidget {
  const _ReciterRow({
    super.key,
    required this.reciter,
    required this.selected,
    this.highlighted = false,
    required this.glow,
    required this.onTap,
  });

  final Reciter reciter;
  final bool selected;
  final bool highlighted;
  final Color glow;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = reciter;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Pressable(
        selected: selected,
        highlighted: highlighted,
        onTap: onTap,
        child: Row(
          children: [
            ReciterAvatar(name: r.name, size: 38),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          r.name,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.ui(
                            13.5,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (r.style != null) ...[
                        const SizedBox(width: AppSpace.sm),
                        _Tag(r.style!),
                      ],
                    ],
                  ),
                  Text(
                    r.arabicName,
                    textDirection: TextDirection.rtl,
                    style: AppTypography.arabicUi(
                      12,
                    ).copyWith(color: context.colors.textTertiary),
                  ),
                ],
              ),
            ),
            AnimatedOpacity(
              opacity: selected ? 1 : 0,
              duration: AppMotion.fast,
              child: Icon(Icons.check_circle_rounded, size: 18, color: glow),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(AppRadius.pill),
      border: Border.all(color: context.colors.stroke),
    ),
    child: Text(
      label,
      style: AppTypography.ui(
        9.5,
        weight: FontWeight.w700,
        color: context.colors.textSecondary,
      ),
    ),
  );
}
