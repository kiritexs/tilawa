import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tilawa/presentation/settings/providers/settings_controller.dart';

/// What the window shows: the full player, the mini bar, or the floating
/// lyrics.
enum WindowMode { full, mini, overlay }

/// The mode the screen draws. It follows the settings and the floating
/// lyrics, but `DesktopWiring` switches it only in the middle of a
/// `ModeTransition`, while the content is faded out, so the layout and
/// the window's size never disagree on screen.
final presentedModeProvider = NotifierProvider<PresentedMode, WindowMode>(
  PresentedMode.new,
);

class PresentedMode extends Notifier<WindowMode> {
  // A fresh launch never opens the floating lyrics (see OverlayController).
  @override
  WindowMode build() =>
      ref.read(settingsProvider).mini ? WindowMode.mini : WindowMode.full;

  void show(WindowMode mode) => state = mode;
}
