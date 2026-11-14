import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/core/theme/app_typography.dart';

/// The pickers' search box: glass fill, focus on open, Enter to accept.
class SearchField extends StatelessWidget {
  const SearchField({
    super.key,
    required this.hint,
    required this.onChanged,
    this.onSubmit,
    this.onArrowDown,
    this.onArrowUp,
    this.keyboardType,
  });

  final String hint;
  final ValueChanged<String> onChanged;
  final VoidCallback? onSubmit;
  final VoidCallback? onArrowDown;
  final VoidCallback? onArrowUp;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
      borderSide: BorderSide.none,
    );
    return Focus(
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent) {
          if (event.logicalKey == LogicalKeyboardKey.arrowDown &&
              onArrowDown != null) {
            onArrowDown!();
            return KeyEventResult.handled;
          }
          if (event.logicalKey == LogicalKeyboardKey.arrowUp &&
              onArrowUp != null) {
            onArrowUp!();
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: TextField(
        autofocus: true,
        onChanged: onChanged,
        onSubmitted: (_) => onSubmit?.call(),
        keyboardType: keyboardType,
        cursorColor: context.colors.accent,
        style: AppTypography.ui(13.5),
        inputFormatters: [LengthLimitingTextInputFormatter(40)],
        decoration: InputDecoration(
          isDense: true,
          hintText: hint,
          hintStyle: AppTypography.ui(13, color: context.colors.textTertiary),
          prefixIcon: Icon(
            Icons.search_rounded,
            size: 18,
            color: context.colors.textTertiary,
          ),
          filled: true,
          fillColor: context.colors.glass,
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
          border: border,
          enabledBorder: border,
          focusedBorder: border.copyWith(
            borderSide: BorderSide(color: context.colors.stroke),
          ),
        ),
      ),
    );
  }
}
