import 'package:material_ui/material_ui.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/core/theme/app_typography.dart';
import 'package:tilawa/presentation/widgets/common/pressable.dart';
import 'package:tilawa/presentation/widgets/common/search_field.dart';

/// The search box at the top of a picker. For a list, the arrow keys move
/// through its [count] rows from [selected] (-1: none yet).
class PickerSearch extends StatelessWidget {
  const PickerSearch({
    super.key,
    required this.hint,
    required this.onChanged,
    required this.onSubmit,
    this.keyboardType,
    this.count = 0,
    this.selected = -1,
    this.onMove,
  });

  final String hint;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmit;
  final TextInputType? keyboardType;
  final int count;
  final int selected;

  /// The row the arrow keys went to, and whether they went [down].
  final void Function(int row, {required bool down})? onMove;

  void _move({required bool down}) {
    if (count == 0) return;
    onMove!(
      down
          ? (selected + 1).clamp(0, count - 1)
          : (selected < 0 ? count - 1 : (selected - 1).clamp(0, count - 1)),
      down: down,
    );
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpace.lg,
      AppSpace.xs,
      AppSpace.lg,
      AppSpace.sm,
    ),
    child: SearchField(
      hint: hint,
      onChanged: onChanged,
      onSubmit: onSubmit,
      keyboardType: keyboardType,
      onArrowDown: onMove == null ? null : () => _move(down: true),
      onArrowUp: onMove == null ? null : () => _move(down: false),
    ),
  );
}

/// A line where the list would be: nothing matches, or it couldn't be
/// read, with a button to try again.
class PickerMessage extends StatelessWidget {
  const PickerMessage(this.text, {super.key, this.action, this.onAction});

  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(AppSpace.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            text,
            textAlign: TextAlign.center,
            style: AppTypography.ui(12.5, color: context.colors.textTertiary),
          ),
          if (action case final a?) ...[
            const SizedBox(height: AppSpace.md),
            Pressable(
              onTap: onAction,
              selected: true,
              radius: AppRadius.pill,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              child: Text(
                a,
                style: AppTypography.ui(12.5, weight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}
