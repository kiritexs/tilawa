import 'package:flutter/foundation.dart';
import 'package:tilawa/domain/entities/player_action.dart';
import 'package:tilawa/domain/entities/shortcut.dart';

/// Keycap labels for a chord, modifiers first. Built from HID codes
/// directly because Flutter's key debug names are stripped in release.
List<String> chordLabels(Shortcut s) => [
  for (final m in ShortcutModifier.values)
    if (s.modifiers.contains(m)) modifierLabel(m),
  keyLabel(s.keyId),
];

/// Mac keyboards name the modifiers ⌃ ⌥ ⇧ ⌘ (in that order, the order of
/// [ShortcutModifier.values]) and write chords without a "+".
bool get _mac => defaultTargetPlatform == TargetPlatform.macOS;

/// "Ctrl+Alt+K" (on a Mac "⌃⌥K") for whatever [action] is bound to now;
/// null if unbound.
String? boundChord(Map<PlayerAction, Shortcut> shortcuts, PlayerAction action) {
  final s = shortcuts[action];
  return s == null ? null : chordLabels(s).join(_mac ? '' : '+');
}

String modifierLabel(ShortcutModifier m) => switch (m) {
  ShortcutModifier.control => _mac ? '⌃' : 'Ctrl',
  ShortcutModifier.alt => _mac ? '⌥' : 'Alt',
  ShortcutModifier.shift => _mac ? '⇧' : 'Shift',
  ShortcutModifier.meta => _mac ? '⌘' : 'Win',
};

const _named = <int, String>{
  0x00070028: 'Enter',
  0x00070029: 'Esc',
  0x0007002a: 'Backspace',
  0x0007002b: 'Tab',
  0x0007002c: 'Space',
  0x0007002d: '-',
  0x0007002e: '=',
  0x0007002f: '[',
  0x00070030: ']',
  0x00070031: '\\',
  0x00070033: ';',
  0x00070034: "'",
  0x00070035: '`',
  0x00070036: ',',
  0x00070037: '.',
  0x00070038: '/',
  0x00070049: 'Ins',
  0x0007004a: 'Home',
  0x0007004b: 'PgUp',
  0x0007004c: 'Del',
  0x0007004d: 'End',
  0x0007004e: 'PgDn',
  0x0007004f: '→',
  0x00070050: '←',
  0x00070051: '↓',
  0x00070052: '↑',
  0x00070054: 'Num /',
  0x00070055: 'Num *',
  0x00070056: 'Num -',
  0x00070057: 'Num +',
  0x00070058: 'Num Enter',
  0x000c00cd: 'Play/Pause',
  0x000c00b5: 'Next track',
  0x000c00b6: 'Prev track',
  0x000c00b7: 'Stop',
};

String keyLabel(int hid) {
  final named = _named[hid];
  if (named != null) return named;
  if (hid >= 0x00070004 && hid <= 0x0007001d) {
    return String.fromCharCode(0x41 + hid - 0x00070004); // A–Z
  }
  if (hid >= 0x0007001e && hid <= 0x00070027) {
    return '${(hid - 0x0007001e + 1) % 10}'; // 1–9, 0
  }
  if (hid >= 0x0007003a && hid <= 0x00070045) {
    return 'F${hid - 0x0007003a + 1}';
  }
  if (hid >= 0x00070068 && hid <= 0x00070073) {
    return 'F${hid - 0x00070068 + 13}';
  }
  if (hid >= 0x00070059 && hid <= 0x00070062) {
    return 'Num ${(hid - 0x00070059 + 1) % 10}';
  }
  return 'Key ${hid.toRadixString(16)}';
}

/// Keys allowed without a modifier: function and media keys don't type.
bool standsAlone(int hid) =>
    (hid >= 0x0007003a && hid <= 0x00070045) ||
    (hid >= 0x00070068 && hid <= 0x00070073) ||
    (hid & 0xffff0000) == 0x000c0000;
