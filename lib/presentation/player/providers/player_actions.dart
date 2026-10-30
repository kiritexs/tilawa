import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tilawa/domain/entities/player_action.dart';
import 'package:tilawa/presentation/player/providers/player_controller.dart';
import 'package:tilawa/presentation/providers/app_providers.dart';
import 'package:tilawa/presentation/settings/providers/settings_controller.dart';

final playerActionsProvider = Provider<PlayerActions>(PlayerActions.new);

/// One dispatcher for every way of asking the player to do something:
/// hotkeys, the tray menu and the on-screen buttons all land here.
class PlayerActions {
  PlayerActions(this._ref);
  final Ref _ref;

  void run(PlayerAction action) {
    final player = _ref.read(playerProvider.notifier);
    final settings = _ref.read(settingsProvider.notifier);
    switch (action) {
      case PlayerAction.playPause:
        player.togglePlay();
      case PlayerAction.nextVerse:
        player.nextVerse();
      case PlayerAction.prevVerse:
        player.prevVerse();
      case PlayerAction.nextSurah:
        player.nextSurah();
      case PlayerAction.prevSurah:
        player.prevSurah();
      case PlayerAction.cycleRepeat:
        player.cycleRepeat();
      case PlayerAction.volumeUp:
        player.nudgeVolume(5);
      case PlayerAction.volumeDown:
        player.nudgeVolume(-5);
      case PlayerAction.toggleWindow:
        // From the floating lyrics, "show the window" means leave them.
        if (_ref.read(overlayProvider) != OverlayMode.off) {
          _ref.read(overlayProvider.notifier).close();
        } else {
          _ref.read(windowServiceProvider).toggle();
        }
      case PlayerAction.toggleMini:
        if (_ref.read(overlayProvider) == OverlayMode.off) {
          settings.toggleMini();
        }
      case PlayerAction.toggleOverlay:
        _ref.read(overlayProvider.notifier).toggle();
      case PlayerAction.toggleOverlayLock:
        // Locks whichever floating view is up: the lyrics, or the mini
        // view (shown, lyrics off); otherwise opens the lyrics.
        final miniShown =
            _ref.read(overlayProvider) == OverlayMode.off &&
            _ref.read(settingsProvider).mini &&
            _ref.read(windowServiceProvider).visible.value;
        if (miniShown) {
          _ref.read(miniLockProvider.notifier).toggle();
        } else {
          _ref.read(overlayProvider.notifier).lockOrOpen();
        }
    }
  }
}

/// The floating lyrics: off; on and unlocked (drag to move, toolbar on
/// hover); or on and locked (clicks pass through to the windows below).
enum OverlayMode { off, unlocked, locked }

final overlayProvider = NotifierProvider<OverlayController, OverlayMode>(
  OverlayController.new,
);

/// Not persisted: a fresh launch always opens the normal window, so a
/// click-through overlay can never be the only way back into the app.
class OverlayController extends Notifier<OverlayMode> {
  @override
  OverlayMode build() => OverlayMode.off;

  /// On (locked or not, as last left) / off.
  void toggle() => state = state == OverlayMode.off ? _onMode : OverlayMode.off;

  OverlayMode get _onMode => ref.read(settingsProvider).overlayLocked
      ? OverlayMode.locked
      : OverlayMode.unlocked;

  /// The lock hotkey: flips the lock, or opens the lyrics unlocked (ready
  /// to move) if they're off. A locked overlay ignores the mouse, so a
  /// key is the quickest way back to dragging it.
  void lockOrOpen() {
    if (state != OverlayMode.off) return toggleLock();
    ref
        .read(settingsProvider.notifier)
        .update((s) => s.copyWith(overlayLocked: false));
    state = OverlayMode.unlocked;
  }

  /// Locked lets clicks through; unlocked can be dragged. Remembered.
  void toggleLock() {
    if (state == OverlayMode.off) return;
    final lock = state == OverlayMode.unlocked;
    state = lock ? OverlayMode.locked : OverlayMode.unlocked;
    ref
        .read(settingsProvider.notifier)
        .update((s) => s.copyWith(overlayLocked: lock));
  }

  void close() => state = OverlayMode.off;

  /// Show the floating lyrics bottom-centre on [screenId], turning them on
  /// if needed. The choice is remembered.
  void showOn(String screenId) {
    ref
        .read(settingsProvider.notifier)
        .update(
          (s) => s.copyWith(overlayScreen: screenId, overlayFrame: const []),
        );
    if (state == OverlayMode.off) {
      state = _onMode;
    } else {
      // Already up: ask the wiring to move it (even to the same screen,
      // which snaps it back to bottom-centre after a drag).
      ref.read(overlayMoveProvider.notifier).request();
    }
  }
}

/// The mini view locked: clicks pass through it to the windows below, and
/// its controls stay hidden; the lock in its top corner (UnlockCorner),
/// the tray or the lock hotkey unlock it. Not persisted, like the lyrics'
/// lock: a fresh launch never opens a window that ignores the mouse.
/// `DesktopWiring` applies it, and drops it when the mini view goes.
final miniLockProvider = NotifierProvider<MiniLock, bool>(MiniLock.new);

class MiniLock extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
  void unlock() => state = false;
}

/// Bumped when the visible floating lyrics should move to the screen in
/// `AppSettings.overlayScreen`; `DesktopWiring` listens.
final overlayMoveProvider = NotifierProvider<OverlayMoveRequests, int>(
  OverlayMoveRequests.new,
);

class OverlayMoveRequests extends Notifier<int> {
  @override
  int build() => 0;

  void request() => state++;
}

/// Which overlay panel covers the stage.
enum PlayerPanel { none, surahs, verses, reciters, settings, hifz }

final panelProvider = NotifierProvider<PanelController, PlayerPanel>(
  PanelController.new,
);

class PanelController extends Notifier<PlayerPanel> {
  @override
  PlayerPanel build() => PlayerPanel.none;

  /// Opening a panel from the mini view grows the window first: pickers
  /// need the room.
  void open(PlayerPanel p) {
    if (p != PlayerPanel.none && ref.read(settingsProvider).mini) {
      ref.read(settingsProvider.notifier).toggleMini();
    }
    state = state == p ? PlayerPanel.none : p;
  }

  void close() => state = PlayerPanel.none;
}
