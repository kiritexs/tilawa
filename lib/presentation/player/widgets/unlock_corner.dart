import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/presentation/providers/app_providers.dart';

/// The way back from a locked floating view (the lyrics or the mini view):
/// [child], the view's own controls as they were before locking (with the
/// lock now closed), fades in while the cursor rests on it. Invisible
/// otherwise.
///
/// A locked window lets clicks through and gets no mouse events at all, so
/// this asks for the cursor's position a few times a second, and the
/// window takes clicks again only while the cursor is on the lock.
class UnlockCorner extends ConsumerStatefulWidget {
  const UnlockCorner({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<UnlockCorner> createState() => _UnlockCornerState();
}

class _UnlockCornerState extends ConsumerState<UnlockCorner> {
  static const _every = Duration(milliseconds: 120);

  /// How far around the lock the cursor counts as on it: a little slack
  /// for a hand coming to rest, and for the window's invisible border.
  static const _slack = 14.0;

  Timer? _poll;
  bool _near = false;
  bool _asking = false;

  @override
  void initState() {
    super.initState();
    _poll = Timer.periodic(_every, (_) => _check());
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _check() async {
    final window = ref.read(windowServiceProvider);
    final box = context.findRenderObject() as RenderBox?;
    if (_asking || !window.visible.value || box == null || !box.hasSize) {
      return;
    }
    _asking = true;
    try {
      final cursor = await window.cursorInWindow();
      if (!mounted) return;
      final zone = (box.localToGlobal(Offset.zero) & box.size).inflate(_slack);
      final near = zone.contains(cursor);
      if (near == _near) return;
      setState(() => _near = near);
      if (window.canClickThrough) await window.setClickThrough(!near);
    } on Object {
      // No cursor position this time; the next tick asks again.
    } finally {
      _asking = false;
    }
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: !_near,
    child: AnimatedOpacity(
      opacity: _near ? 1 : 0,
      duration: AppMotion.fast,
      child: widget.child,
    ),
  );
}
