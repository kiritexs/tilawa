import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/core/theme/app_typography.dart';
import 'package:tilawa/presentation/l10n/l10n.dart';
import 'package:tilawa/presentation/providers/app_providers.dart';
import 'package:tilawa/presentation/settings/providers/settings_controller.dart';

/// Which meaning shows under the verse: none, a translation, or the short
/// Arabic tafsir. Each entry is named in its own language.
class TranslationPicker extends ConsumerWidget {
  const TranslationPicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = ref.watch(settingsProvider.select((s) => s.translationId));
    final sources = ref.read(quranRepositoryProvider).translationSources();
    final current = sources.where((t) => t.id == id).firstOrNull;
    final colors = context.colors;
    final l = context.l10n;
    TextStyle label(bool selected) => AppTypography.ui(
      12.5,
      weight: selected ? FontWeight.w700 : FontWeight.w500,
      color: selected ? colors.accent : colors.textPrimary,
    );

    return PopupMenuButton<int>(
      tooltip: l.settingsTranslationTooltip,
      color: colors.tooltip,
      constraints: const BoxConstraints(maxHeight: 420, minWidth: 220),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(color: colors.stroke),
      ),
      onSelected: (v) => ref
          .read(settingsProvider.notifier)
          .update((s) => s.copyWith(translationId: v)),
      itemBuilder: (_) => [
        PopupMenuItem(
          value: 0,
          height: 34,
          child: Text(l.settingsTranslationNone, style: label(id == 0)),
        ),
        for (final t in sources)
          PopupMenuItem(
            value: t.id,
            height: 40,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(t.language, style: label(t.id == id)),
                Text(
                  t.name,
                  textDirection: t.rtl ? TextDirection.rtl : TextDirection.ltr,
                  style: AppTypography.ui(10.5, color: colors.textTertiary),
                ),
              ],
            ),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 170),
              child: Text(
                current == null
                    ? l.settingsTranslationNone
                    : '${current.language} · ${current.name}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.ui(
                  12,
                  weight: FontWeight.w600,
                  color: current == null ? colors.textSecondary : colors.accent,
                ),
              ),
            ),
            Icon(
              Icons.expand_more_rounded,
              size: 16,
              color: colors.textTertiary,
            ),
          ],
        ),
      ),
    );
  }
}
