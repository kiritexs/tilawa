import 'package:tilawa/domain/entities/player_action.dart';

enum ShortcutModifier { control, alt, shift, meta }

/// A global key chord. [keyId] is the key's USB HID usage code — a
/// platform-neutral standard, so the domain never sees a framework type.
class Shortcut {
  const Shortcut(this.keyId, this.modifiers);

  final int keyId;
  final Set<ShortcutModifier> modifiers;

  @override
  bool operator ==(Object other) =>
      other is Shortcut &&
      other.keyId == keyId &&
      other.modifiers.length == modifiers.length &&
      other.modifiers.containsAll(modifiers);

  @override
  int get hashCode => Object.hash(keyId, Object.hashAllUnordered(modifiers));
}

/// USB HID usage codes for the default chords.
abstract final class HidKey {
  static const space = 0x0007002c;
  static const arrowRight = 0x0007004f;
  static const arrowLeft = 0x00070050;
  static const pageDown = 0x0007004e;
  static const pageUp = 0x0007004b;
  static const keyR = 0x00070015;
  static const equal = 0x0007002e;
  static const minus = 0x0007002d;
  static const keyQ = 0x00070014;
  static const keyP = 0x00070013;
  static const keyM = 0x00070010;
  static const keyL = 0x0007000f;
  static const keyK = 0x0007000e;
}

const _ctrlAlt = {ShortcutModifier.control, ShortcutModifier.alt};

/// Ctrl+Alt chords: rarely taken system-wide, easy to reach one-handed.
/// Play/Pause is P, not Space: ⌃⌥Space is macOS's input-source switcher
/// (taken whenever two keyboard layouts are on, as with Arabic + English),
/// and a Space chord can't be grabbed system-wide on Linux. Saved settings
/// keep whatever chord they hold.
const defaultShortcuts = <PlayerAction, Shortcut>{
  PlayerAction.playPause: Shortcut(HidKey.keyP, _ctrlAlt),
  PlayerAction.nextVerse: Shortcut(HidKey.arrowRight, _ctrlAlt),
  PlayerAction.prevVerse: Shortcut(HidKey.arrowLeft, _ctrlAlt),
  PlayerAction.nextSurah: Shortcut(HidKey.pageDown, _ctrlAlt),
  PlayerAction.prevSurah: Shortcut(HidKey.pageUp, _ctrlAlt),
  PlayerAction.cycleRepeat: Shortcut(HidKey.keyR, _ctrlAlt),
  PlayerAction.volumeUp: Shortcut(HidKey.equal, _ctrlAlt),
  PlayerAction.volumeDown: Shortcut(HidKey.minus, _ctrlAlt),
  PlayerAction.toggleWindow: Shortcut(HidKey.keyQ, _ctrlAlt),
  PlayerAction.toggleMini: Shortcut(HidKey.keyM, _ctrlAlt),
  PlayerAction.toggleOverlay: Shortcut(HidKey.keyL, _ctrlAlt),
  PlayerAction.toggleOverlayLock: Shortcut(HidKey.keyK, _ctrlAlt),
};

/// Binds [shortcut] to [action] in [current]. A chord triggers one action
/// only, so whoever held it before loses it. `null` unbinds [action].
Map<PlayerAction, Shortcut> rebindShortcut(
  Map<PlayerAction, Shortcut> current,
  PlayerAction action,
  Shortcut? shortcut,
) {
  final next = {
    for (final e in current.entries)
      if (e.key != action && e.value != shortcut) e.key: e.value,
  };
  if (shortcut != null) next[action] = shortcut;
  return next;
}
