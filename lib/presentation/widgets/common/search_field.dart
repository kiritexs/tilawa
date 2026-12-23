import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/core/theme/app_typography.dart';

/// The pickers' search box: glass fill, focus on open, Enter to accept.
class SearchField extends StatefulWidget {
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
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    // Asked for, not `autofocus`: that gives way to whatever has the
    // keyboard already, and in the player something always does.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    // Held down, an arrow keeps moving.
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final move = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowDown => widget.onArrowDown,
      LogicalKeyboardKey.arrowUp => widget.onArrowUp,
      _ => null,
    };
    if (move == null) return KeyEventResult.ignored;
    move();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
      borderSide: BorderSide.none,
    );
    return Focus(
      onKeyEvent: _onKey,
      skipTraversal: true,
      child: TextField(
        focusNode: _focus,
        onChanged: widget.onChanged,
        // Enter with nothing to pick keeps the field, to type on.
        onEditingComplete: () {},
        onSubmitted: (_) => widget.onSubmit?.call(),
        keyboardType: widget.keyboardType,
        cursorColor: context.colors.accent,
        style: AppTypography.ui(13.5),
        inputFormatters: [LengthLimitingTextInputFormatter(40)],
        decoration: InputDecoration(
          isDense: true,
          hintText: widget.hint,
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
