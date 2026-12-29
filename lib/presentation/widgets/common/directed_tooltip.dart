import 'package:material_ui/material_ui.dart';

/// A tooltip whose [message] is in a language of its own: a tooltip takes
/// the direction of what it's on, and an English "(is) the book" on an
/// Arabic word came out as "the book (is)".
class DirectedTooltip extends StatelessWidget {
  const DirectedTooltip({
    super.key,
    required this.message,
    required this.rtl,
    required this.waitDuration,
    required this.child,
  });

  final String message;
  final bool rtl;
  final Duration waitDuration;
  final Widget child;

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
    child: Tooltip(
      message: message,
      waitDuration: waitDuration,
      child: Directionality(
        textDirection: Directionality.of(context),
        child: child,
      ),
    ),
  );
}
