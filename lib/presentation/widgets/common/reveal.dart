import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:tilawa/core/theme/app_tokens.dart';

/// Tells when controls that are usually out of the way ([Reveal]) are
/// wanted: the cursor is over [child], or the keyboard is on something in
/// it. Without the second, Tab went to buttons nobody could see.
class RevealArea extends StatefulWidget {
  const RevealArea({
    super.key,
    required this.onChanged,
    this.cursor = MouseCursor.defer,
    required this.child,
  });

  final ValueChanged<bool> onChanged;
  final MouseCursor cursor;
  final Widget child;

  @override
  State<RevealArea> createState() => _RevealAreaState();
}

class _RevealAreaState extends State<RevealArea> {
  bool _hover = false, _focus = false;

  void _set({bool? hover, bool? focus}) {
    final was = _hover || _focus;
    _hover = hover ?? _hover;
    _focus = focus ?? _focus;
    if (mounted && was != (_hover || _focus)) widget.onChanged(!was);
  }

  @override
  Widget build(BuildContext context) => MouseRegion(
    cursor: widget.cursor,
    onEnter: (_) => _set(hover: true),
    onExit: (_) {
      // The cursor leaving puts everything away, a button reached with Tab
      // too: nothing else would.
      if (_focus) FocusManager.instance.primaryFocus?.unfocus();
      _set(hover: false);
    },
    child: Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: (on) => _set(focus: on),
      child: widget.child,
    ),
  );
}

/// Controls that fade in while [show]. Hidden, they can still be reached
/// with Tab (which shows them, see [RevealArea]) and by a screen reader;
/// [locked], by nothing.
class Reveal extends StatefulWidget {
  const Reveal({
    super.key,
    required this.show,
    this.locked = false,
    this.slide = Offset.zero,
    required this.child,
  });

  final bool show, locked;

  /// Where they come from, as a part of their size.
  final Offset slide;
  final Widget child;

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> {
  void _changed() => setState(() {});

  @override
  void initState() {
    super.initState();
    SemanticsBinding.instance.addSemanticsEnabledListener(_changed);
  }

  @override
  void dispose() {
    SemanticsBinding.instance.removeSemanticsEnabledListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final show = widget.show && !widget.locked;
    return ExcludeFocus(
      excluding: widget.locked,
      child: IgnorePointer(
        // Ignoring the pointer also takes the buttons' actions from screen
        // readers.
        ignoring:
            widget.locked ||
            (!show && !SemanticsBinding.instance.semanticsEnabled),
        child: AnimatedOpacity(
          opacity: show ? 1 : 0,
          alwaysIncludeSemantics: !widget.locked,
          duration: AppMotion.medium,
          child: AnimatedSlide(
            offset: show ? Offset.zero : widget.slide,
            duration: AppMotion.medium,
            curve: AppMotion.emphasized,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
