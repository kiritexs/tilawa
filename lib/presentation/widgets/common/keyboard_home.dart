import 'package:flutter/widgets.dart';

/// Where the keyboard rests when nothing else has it, so the shortcuts
/// around [child] always hear their keys.
///
/// Focus that is let go (a search field on Enter or a click beside it, a
/// panel that closed with it) goes to the route's scope, which is above the
/// shortcuts: Space, Esc and the letter keys did nothing until a Tab or an
/// arrow brought it back. This takes it instead.
///
/// So it does when the app comes back to the front: Flutter then returns
/// the keyboard to what had it, and to nothing if that is gone meanwhile
/// (the button of a verse that has passed).
class KeyboardHome extends StatefulWidget {
  const KeyboardHome({super.key, required this.child});

  final Widget child;

  @override
  State<KeyboardHome> createState() => _KeyboardHomeState();
}

/// Takes the keyboard once shown, for something that opens over the player
/// (`autofocus` gives way to whatever has the keyboard already).
class FocusOnOpen extends StatefulWidget {
  const FocusOnOpen({super.key, required this.child});

  final Widget child;

  @override
  State<FocusOnOpen> createState() => _FocusOnOpenState();
}

class _FocusOnOpenState extends State<FocusOnOpen> {
  final _node = FocusNode(debugLabel: 'FocusOnOpen', skipTraversal: true);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _node.requestFocus();
    });
  }

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Focus(focusNode: _node, child: widget.child);
}

class _KeyboardHomeState extends State<KeyboardHome> {
  final _node = FocusNode(debugLabel: 'KeyboardHome', skipTraversal: true);
  late final AppLifecycleListener _app;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_takeIfFree);
    _app = AppLifecycleListener(onResume: _takeIfLost);
  }

  /// After a frame: Flutter gives the keyboard back first.
  void _takeIfLost() {
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        final focus = FocusManager.instance;
        final now = focus.primaryFocus;
        if (mounted && (now == null || now == focus.rootScope)) {
          _node.requestFocus();
        }
      })
      ..ensureVisualUpdate();
  }

  void _takeIfFree() {
    final scope = _node.enclosingScope;
    if (scope != null && FocusManager.instance.primaryFocus == scope) {
      _node.requestFocus();
    }
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_takeIfFree);
    _app.dispose();
    _node.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Focus(focusNode: _node, autofocus: true, child: widget.child);
}
