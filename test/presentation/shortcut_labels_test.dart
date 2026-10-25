import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tilawa/domain/entities/player_action.dart';
import 'package:tilawa/domain/entities/shortcut.dart';
import 'package:tilawa/presentation/settings/widgets/shortcut_labels.dart';

void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('Windows and Linux spell the modifiers out, joined by +', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    expect(
      boundChord(defaultShortcuts, PlayerAction.playPause),
      'Ctrl+Alt+Space',
    );
  });

  test('a Mac uses ⌃ ⌥ ⇧ ⌘, in that order, with no +', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    expect(boundChord(defaultShortcuts, PlayerAction.playPause), '⌃⌥Space');
    const all = Shortcut(HidKey.keyK, {
      ShortcutModifier.meta,
      ShortcutModifier.shift,
      ShortcutModifier.alt,
      ShortcutModifier.control,
    });
    expect(chordLabels(all), ['⌃', '⌥', '⇧', '⌘', 'K']);
  });
}
