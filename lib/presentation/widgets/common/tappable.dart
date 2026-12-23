import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// How a [Tappable] should look right now. [focus] is the keyboard's: it
/// shows for someone moving with Tab, not after a click.
typedef TapLook = ({bool hover, bool down, bool focus});

/// What every button here is made of. Takes clicks, Tab, Enter and Space,
/// and tells screen readers it's a button, called [label] or whatever text
/// it holds. The looks are the caller's ([builder]).
class Tappable extends StatefulWidget {
  const Tappable({
    super.key,
    required this.onTap,
    required this.builder,
    this.label,
    this.selected = false,
  });

  /// Null while it can't be used.
  final VoidCallback? onTap;
  final Widget Function(BuildContext context, TapLook look) builder;

  /// For buttons without text.
  final String? label;
  final bool selected;

  @override
  State<Tappable> createState() => _TappableState();
}

class _TappableState extends State<Tappable> {
  bool _hover = false, _down = false, _focus = false;

  /// Bound here, not left to the app's own: the player's Space (play or
  /// pause) sits closer to the button than those and would win.
  static const _press = {
    SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
    SingleActivator(LogicalKeyboardKey.numpadEnter): ActivateIntent(),
    SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
  };

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return MergeSemantics(
      child: Semantics(
        button: true,
        enabled: enabled,
        selected: widget.selected ? true : null,
        label: widget.label,
        child: FocusableActionDetector(
          enabled: enabled,
          mouseCursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
          shortcuts: _press,
          actions: {
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) {
                widget.onTap?.call();
                return null;
              },
            ),
          },
          onShowHoverHighlight: (v) => setState(() => _hover = v),
          onShowFocusHighlight: (v) => setState(() => _focus = v),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => setState(() => _down = true),
            onTapCancel: () => setState(() => _down = false),
            onTapUp: (_) => setState(() => _down = false),
            onTap: widget.onTap,
            child: widget.builder(context, (
              hover: _hover && enabled,
              down: _down && enabled,
              focus: _focus,
            )),
          ),
        ),
      ),
    );
  }
}
