import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/core/theme/app_typography.dart';
import 'package:tilawa/domain/entities/quran.dart';
import 'package:tilawa/presentation/l10n/l10n.dart';
import 'package:tilawa/presentation/settings/providers/settings_controller.dart';
import 'package:tilawa/presentation/widgets/common/pressable.dart';
import 'package:tilawa/presentation/widgets/common/quran_text.dart';

/// Every bundled Qur'an font, each previewing the same verse (2:2: it has
/// pause marks, a dagger alif and shadda), so they can be compared side by
/// side. Picking one changes the verse view at once.
class FontPicker extends ConsumerWidget {
  const FontPicker({super.key});

  static const _sample = Word(
    position: 0,
    text: 'ذَٰلِكَ ٱلْكِتَـٰبُ لَا رَيْبَۛ فِيهِۛ هُدًۭى لِّلْمُتَّقِينَ',
    textQpc: 'ذَٰلِكَ ٱلۡكِتَٰبُ لَا رَيۡبَۛ فِيهِۛ هُدٗى لِّلۡمُتَّقِينَ',
  );

  static String _note(AppLocalizations l, QuranFace face) => switch (face.id) {
    'kfgqpc-2010' => l.fontNoteKfgqpc2010,
    'amiri-quran' => l.fontNoteAmiriQuran,
    'scheherazade-new' => l.fontNoteScheherazadeNew,
    _ => face.note,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(settingsProvider.select((s) => s.quranFont));
    final l = context.l10n;
    return Column(
      children: [
        for (final face in QuranFace.all)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.xs),
            child: Pressable(
              selected: face.id == current,
              onTap: () => ref
                  .read(settingsProvider.notifier)
                  .update((s) => s.copyWith(quranFont: face.id)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          face.label,
                          style: AppTypography.ui(
                            12.5,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (face.id == current)
                        Icon(
                          Icons.check_circle_rounded,
                          size: 16,
                          color: context.colors.accent,
                        ),
                    ],
                  ),
                  Text(
                    _note(l, face),
                    style: AppTypography.ui(
                      10.5,
                      color: context.colors.textTertiary,
                    ),
                  ),
                  const SizedBox(height: AppSpace.xs),
                  Text(
                    _sample.textFor(face),
                    style: AppTypography.quran(22, face),
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
