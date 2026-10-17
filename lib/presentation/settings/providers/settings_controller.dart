import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tilawa/domain/entities/app_settings.dart';
import 'package:tilawa/domain/entities/player_action.dart';
import 'package:tilawa/domain/entities/shortcut.dart';
import 'package:tilawa/presentation/providers/app_providers.dart';

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);

/// The single source of truth for settings. The window, tray and hotkeys
/// follow it (bootstrap/desktop_wiring.dart), never the other way round.
class SettingsController extends Notifier<AppSettings> {
  Timer? _debounce;

  @override
  AppSettings build() {
    ref.onDispose(() => _debounce?.cancel());
    return ref.read(settingsRepositoryProvider).load();
  }

  void update(AppSettings Function(AppSettings s) change) {
    state = change(state);
    _debounce?.cancel();
    // Volume drags and verse ticks write often; coalesce them.
    _debounce = Timer(const Duration(milliseconds: 500), flush);
  }

  Future<void> flush() {
    _debounce?.cancel();
    return ref.read(settingsRepositoryProvider).save(state);
  }

  void setShortcut(PlayerAction action, Shortcut? shortcut) => update(
    (s) => s.copyWith(shortcuts: rebindShortcut(s.shortcuts, action, shortcut)),
  );

  void resetShortcuts() =>
      update((s) => s.copyWith(shortcuts: defaultShortcuts));

  void toggleMini() => update((s) => s.copyWith(mini: !s.mini));

  void toggleUntimedText() =>
      update((s) => s.copyWith(showUntimedText: !s.showUntimedText));

  void toggleAlwaysOnTop() =>
      update((s) => s.copyWith(alwaysOnTop: !s.alwaysOnTop));
}
