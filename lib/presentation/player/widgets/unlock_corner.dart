import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tilawa/core/theme/app_theme.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/presentation/l10n/l10n.dart';
import 'package:tilawa/presentation/providers/app_providers.dart';
import 'package:tilawa/presentation/widgets/common/glass_icon_button.dart';

/// The way back from a locked floating view (the lyrics or the mini view):
/// a small lock that fades in while the cursor rests on it, where the lock
/// button was. Invisible otherwise.
///
/// A locked window lets clicks through and gets no mouse events at all, so
/// this asks for the cursor's position a few times a second, and the
/// window takes clicks again only while the cursor is on the lock.
class UnlockCorner extends ConsumerStatefulWidget {
  const UnlockCorner({super.key, required this.onUnlock});

  final VoidCallback onUnlock;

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
      // Its own dark pill, so it reads over any text colour and plate.
      child: Theme(
        data: AppTheme.of(TilawaColors.night),
        child: Builder(
          builder: (context) => DecoratedBox(
            decoration: BoxDecoration(
              color: context.colors.tooltip,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(color: context.colors.stroke),
            ),
            child: GlassIconButton(
              icon: Icons.lock_rounded,
              size: 28,
              iconSize: 15,
              active: true,
              tooltip: context.l10n.unlockView,
              onTap: widget.onUnlock,
            ),
          ),
        ),
      ),
    ),
  );
}
