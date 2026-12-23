import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// Keeps the mouse wheel to [child], a scroll view: at its end the view no
/// longer takes the wheel, and the next notch would turn the volume of the
/// player around it.
class WheelStop extends StatelessWidget {
  const WheelStop({super.key, this.enabled = true, required this.child});

  final bool enabled;
  final Widget child;

  @override
  Widget build(BuildContext context) => Listener(
    onPointerSignal: !enabled
        ? null
        : (e) => GestureBinding.instance.pointerSignalResolver.register(
            e,
            (_) {},
          ),
    child: child,
  );
}
