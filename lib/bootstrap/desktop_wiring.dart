import 'dart:async';
import 'dart:io' show Platform;
import 'dart:ui' show AppExitResponse;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tilawa/core/network/update_test_server.dart';
import 'package:tilawa/core/platform/audio_engine.dart';
import 'package:tilawa/core/platform/hotkey_service.dart';
import 'package:tilawa/core/platform/media_controls_service.dart';
import 'package:tilawa/core/platform/process_exit.dart';
import 'package:tilawa/core/platform/screen_awake.dart';
import 'package:tilawa/core/platform/startup_service.dart';
import 'package:tilawa/core/platform/tray_service.dart';
import 'package:tilawa/core/platform/window_service.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/domain/entities/player_action.dart';
import 'package:tilawa/domain/entities/shortcut.dart';
import 'package:tilawa/presentation/player/providers/player_actions.dart';
import 'package:tilawa/presentation/player/providers/player_controller.dart';
import 'package:tilawa/presentation/player/providers/window_mode.dart';
import 'package:tilawa/presentation/player/widgets/mode_transition.dart';
import 'package:tilawa/presentation/settings/providers/settings_controller.dart';
import 'package:tilawa/domain/rules/sleep_timer.dart';
import 'package:tilawa/presentation/l10n/l10n.dart';
import 'package:tilawa/presentation/player/player_labels.dart';
import 'package:tilawa/presentation/player/providers/sleep_controller.dart';
import 'package:tilawa/presentation/player/widgets/sleep_button.dart';
import 'package:tilawa/presentation/settings/widgets/shortcut_labels.dart';
import 'package:tilawa/domain/rules/updates.dart';
import 'package:tilawa/presentation/providers/app_providers.dart';
import 'package:tilawa/presentation/updates/update_controller.dart';

/// Connects the OS surfaces (tray, global hotkeys, window) to app state.
/// Flow is one way: state changes → these surfaces update; surface events
/// → [PlayerActions]. No surface keeps its own copy of a setting.
class DesktopWiring {
  DesktopWiring({
    required this.container,
    required this.window,
    required this.hotkeys,
    required this.engine,
    required this.startup,
    required this.media,
    this.updateTestNow = false,
  });

  /// A test build's start argument: look for an update and install it at
  /// once, without clicks (documents/setup.md, "Testing an update").
  static const updateTestNowArg = '--update-test-now';

  final ProviderContainer container;
  final WindowService window;
  final HotkeyService hotkeys;
  final AudioEngine engine;
  final StartupService startup;
  final MediaControlsService media;

  /// [updateTestNowArg] was given; acted on only in a test build.
  final bool updateTestNow;
  late final TrayService _tray = TrayService(
    onLeftClick: _showOrToggle,
    beforeMenu: _refreshTray,
  );

  /// Window changes (mini, floating lyrics) run one after another, never
  /// interleaved, however fast the keys are pressed.
  Future<void> _windowOps = Future.value();

  /// Queues [op]; one that fails doesn't block the ones after it.
  void _queue(Future<void> Function() op) {
    _windowOps = _windowOps.then((_) => op()).catchError((Object e) {
      if (kDebugMode) debugPrint('[window] $e');
    });
  }

  ModeTransition get _transition => container.read(modeTransitionProvider);
  void _present(WindowMode mode) =>
      container.read(presentedModeProvider.notifier).show(mode);

  OverlayController get _overlay => container.read(overlayProvider.notifier);
  SleepController get _sleep => container.read(sleepProvider.notifier);
  bool get _overlayOn => container.read(overlayProvider) != OverlayMode.off;

  PlayerActions get _actions => container.read(playerActionsProvider);

  /// Set once the tray's Quit has started tearing things down.
  bool _quitting = false;
  AppLifecycleListener? _exitListener;
  final _awake = ScreenAwake();

  /// Looks for a new release when one is due (once a day): soon after
  /// start, then hourly while Tilawa runs. Only ever offers it.
  Timer? _updateStart;
  Timer? _updateEvery;

  /// Did the last update land, then (in a test build started with
  /// [updateTestNowArg]) update at once.
  Future<void> _startUpdates() async {
    final updates = container.read(updateProvider.notifier);
    await updates.confirmStart();
    if (updateTestServer.isEmpty) return;
    final now =
        updateTestNow ||
        await container.read(selfUpdaterProvider).takeTestTrigger();
    if (!now) return;
    await updates.check(manual: true);
    await updates.update();
  }

  void _autoCheckUpdate() {
    final s = container.read(settingsProvider);
    if (s.autoCheckUpdates &&
        updateCheckDue(DateTime.now(), s.lastUpdateCheck)) {
      container.read(updateProvider.notifier).check();
    }
  }

  void _syncAwake() => _awake.set(
    ScreenAwake.wanted(
      enabled: container.read(settingsProvider).keepScreenOn,
      playing: container.read(playerProvider).playing,
      visible: window.visible.value,
    ),
  );

  Future<void> start() async {
    // Build the player now so a cold start loads the last surah.
    container.read(playerProvider);

    // Quitting without the tray's Quit (on macOS: Cmd+Q, Dock → Quit,
    // logging out) asks the app first: save what Quit would have saved.
    _exitListener = AppLifecycleListener(
      onExitRequested: () async {
        if (_quitting) return AppExitResponse.exit;
        try {
          if (_overlayOn) await _saveOverlayPlacement();
          await container.read(settingsProvider.notifier).flush();
          // A download in progress keeps its bytes for next time.
          await _bounded(container.read(selfUpdaterProvider).cancel);
        } catch (e) {
          if (kDebugMode) debugPrint('[quit] $e');
        }
        return AppExitResponse.exit;
      },
    );

    await _tray.init();
    await _refreshTray();
    await _applyHotkeys(container.read(settingsProvider).shortcuts);

    container.listen(
      settingsProvider.select((s) => s.shortcuts),
      (_, next) => _applyHotkeys(next),
    );
    await _syncStartup();

    // Media keys and the Windows media flyout drive the same actions as
    // the hotkeys; the flyout shows the surah, verse and reciter.
    media.buttons.listen(_onMediaButton);
    container.listen(
      playerProvider.select(
        (p) => (p.surah, p.verseNumber, p.reciterId, p.surahInfo != null),
      ),
      (_, _) => _refreshNowPlaying(),
      fireImmediately: true,
    );
    container.listen(
      settingsProvider.select((s) => s.language),
      (_, _) => _refreshNowPlaying(),
    );
    container.listen(
      // As the play button: the media key then offers what it would.
      playerProvider.select((p) => p.showsPlaying),
      (_, playing) => media.setPlaying(playing),
      fireImmediately: true,
    );
    container.listen(
      settingsProvider.select((s) => s.launchAtStartup),
      (_, on) => startup.apply(on),
    );
    // The screen stays on while reciting with the window up, the floating
    // lyrics included; not from the tray, and not if turned off.
    container.listen(
      playerProvider.select((p) => p.playing),
      (_, _) => _syncAwake(),
    );
    container.listen(
      settingsProvider.select((s) => s.keepScreenOn),
      (_, _) => _syncAwake(),
    );
    window.visible.addListener(_syncAwake);
    _syncAwake();
    // The last update's outcome is known before any check.
    unawaited(_startUpdates());
    _updateStart = Timer(const Duration(seconds: 10), _autoCheckUpdate);
    _updateEvery = Timer.periodic(
      const Duration(hours: 1),
      (_) => _autoCheckUpdate(),
    );
    container.listen(
      settingsProvider.select((s) => s.autoCheckUpdates),
      (_, on) => on ? _autoCheckUpdate() : null,
    );
    container.listen(
      updateProvider.select((u) => (u.notice, u.release?.version)),
      (_, _) => _refreshTray(),
    );
    // While the floating lyrics are up they own the window's size and
    // layering; exitOverlay restores both from the current settings.
    container.listen(settingsProvider.select((s) => s.mini), (_, mini) {
      // The lock belongs to the mini view: the full window never ignores
      // the mouse.
      if (!mini) container.read(miniLockProvider.notifier).unlock();
      _queue(() async {
        if (_overlayOn) return;
        await _transition.run(
          shrinking: mini,
          present: () => _present(mini ? WindowMode.mini : WindowMode.full),
          change: () => window.setMini(mini),
          animate: window.visible.value,
        );
      });
    });
    container.listen(settingsProvider.select((s) => s.alwaysOnTop), (_, v) {
      if (!_overlayOn) window.setAlwaysOnTop(v);
    });
    container.listen(miniLockProvider, (_, locked) {
      _queue(() async {
        if (!_overlayOn) await window.setClickThrough(locked);
      });
      _refreshTray();
    });
    container.listen(overlayProvider, (prev, next) {
      // The lyrics take over the window, with a lock of their own.
      if (next != OverlayMode.off) {
        container.read(miniLockProvider.notifier).unlock();
      }
      final from = prev ?? OverlayMode.off;
      _queue(() => _applyOverlay(from, next));
    });
    container.listen(overlayMoveProvider, (_, _) {
      _queue(() async {
        if (!_overlayOn) return;
        await window.moveOverlayTo(
          container.read(settingsProvider).overlayScreen,
        );
        await _saveOverlayPlacement();
      });
    });

    window.settled.addListener(() {
      if (!_overlayOn || _quitting) return;
      _queue(() async {
        if (_overlayOn && !_quitting) await _saveOverlayPlacement();
      });
    });

    container.listen(sleepProvider, (_, _) => _refreshTray());
    window.screensChanged.addListener(_refreshTray);
    // The tray menu reflects a few things; rebuild only when they change.
    container.listen(
      settingsProvider.select(
        (s) => (s.repeat, s.mini, s.alwaysOnTop, s.language),
      ),
      (_, _) => _refreshTray(),
    );
    container.listen(
      playerProvider.select(
        (p) => (p.surah, p.showsPlaying, p.surahInfo != null),
      ),
      (_, _) => _refreshTray(),
    );
    // The verse changes every few seconds: tooltip only, never the menu
    // (rebuilding an open menu would yank it from under the cursor).
    container.listen(
      playerProvider.select((p) => (p.surah, p.verseNumber, p.reciterId)),
      (_, _) => _refreshTooltip(),
    );
  }

  Future<void> _applyOverlay(OverlayMode from, OverlayMode to) async {
    if (to == OverlayMode.off) {
      if (from != OverlayMode.off) {
        await _saveOverlayPlacement();
        final s = container.read(settingsProvider);
        await _transition.run(
          shrinking: false,
          present: () => _present(s.mini ? WindowMode.mini : WindowMode.full),
          change: () => window.exitOverlay(
            mini: s.mini,
            alwaysOnTop: s.alwaysOnTop,
            background: TilawaColors.byId(s.theme).background,
          ),
          animate: window.visible.value,
        );
      }
    } else {
      if (from == OverlayMode.off) {
        final s = container.read(settingsProvider);
        final f = s.overlayFrame;
        await _transition.run(
          shrinking: true,
          present: () => _present(WindowMode.overlay),
          change: () => window.enterOverlay(
            screenId: s.overlayScreen,
            frame: f.length == 4 ? Rect.fromLTWH(f[0], f[1], f[2], f[3]) : null,
          ),
          // From the tray the window is hidden: nothing to fade.
          animate: window.visible.value,
        );
      } else if (to == OverlayMode.locked) {
        // Just dragged into place: remember it.
        await _saveOverlayPlacement();
      }
      await window.setClickThrough(to == OverlayMode.locked);
    }
    await _refreshTray();
  }

  /// Stores the overlay's screen and spot, so it reopens there.
  Future<void> _saveOverlayPlacement() async {
    if (await window.isMinimized) return; // it has no place now
    String screen() => container.read(settingsProvider).overlayScreen;
    final chosen = screen();
    final p = await window.overlayPlacement();
    // Another screen was chosen meanwhile: this is where the lyrics were.
    if (screen() != chosen) return;
    final f = p.frame;
    container
        .read(settingsProvider.notifier)
        .update(
          (s) => s.copyWith(
            overlayScreen: p.screenId,
            overlayFrame: [f.left, f.top, f.width, f.height],
          ),
        );
  }

  /// Windows is the truth for "start with Windows": the installer may
  /// have turned it on, or Task Manager off. The setting follows it, and
  /// an existing entry is rewritten so it points at this copy of the app.
  Future<void> _syncStartup() async {
    final on = await startup.isEnabled();
    final settings = container.read(settingsProvider.notifier);
    if (on != container.read(settingsProvider).launchAtStartup) {
      settings.update((s) => s.copyWith(launchAtStartup: on));
    }
    if (on) await startup.apply(true);
  }

  /// Tray click: leave the floating lyrics if they are up, else the usual
  /// show/hide.
  void _showOrToggle() => _overlayOn ? _overlay.close() : window.toggle();

  Future<void> _applyHotkeys(Map<PlayerAction, Shortcut> shortcuts) =>
      hotkeys.apply({
        for (final e in shortcuts.entries)
          e.key: (
            keyId: e.value.keyId,
            modifiers: {for (final m in e.value.modifiers) m.name},
          ),
      }, (id) => _actions.run(id as PlayerAction));

  void _onMediaButton(MediaButton b) {
    final player = container.read(playerProvider.notifier);
    switch (b) {
      // Play and pause can arrive separately, and say what they want: also
      // while a surah loads, when nothing plays yet.
      case MediaButton.play:
        player.play();
      case MediaButton.pause:
        player.pause();
      case MediaButton.toggle:
        _actions.run(PlayerAction.playPause);
      case MediaButton.next:
        _actions.run(PlayerAction.nextVerse);
      case MediaButton.previous:
        _actions.run(PlayerAction.prevVerse);
      case MediaButton.raise:
        if (!_overlayOn) window.show();
    }
  }

  Future<void> _refreshNowPlaying() {
    final p = container.read(playerProvider);
    final info = p.surahInfo;
    final reciter = container
        .read(playerProvider.notifier)
        .reciters
        .where((r) => r.id == p.reciterId)
        .firstOrNull;
    final l = l10nFor(container.read(settingsProvider).language);
    return media.nowPlaying(
      title: info == null
          ? 'Tilawa'
          : '${surahName(l, info)} ${p.surah}:${p.verseNumber}',
      artist: reciter == null ? '' : reciterName(l, reciter),
      album: l.localeName == 'ar' ? 'تلاوة' : 'Tilawa',
    );
  }

  Future<void> _refreshTooltip() {
    final p = container.read(playerProvider);
    final l = l10nFor(container.read(settingsProvider).language);
    final info = p.surahInfo;
    final name = info == null ? '' : '${surahName(l, info)} ';
    return _tray.setTooltip('Tilawa — $name${p.surah}:${p.verseNumber}');
  }

  Future<void> _refreshTray() async {
    final s = container.read(settingsProvider);
    final l = l10nFor(s.language);
    final p = container.read(playerProvider);
    final overlay = container.read(overlayProvider);
    final sleep = container.read(sleepProvider);
    final update = container.read(updateProvider);
    final screens = await window.screens();
    TrayEntry act(PlayerAction a, [String? label]) =>
        TrayEntry(label ?? actionLabel(l, a), onClick: () => _actions.run(a));
    await _tray.setMenu([
      TrayEntry(
        p.surahInfo == null
            ? 'Tilawa'
            : '${p.surahInfo!.nameSimple} · ${p.surahInfo!.nameArabic}',
      ),
      const TrayEntry.separator(),
      if (update.notice) ...[
        // Brings up the window with the notice; the user chooses there.
        TrayEntry(
          l.trayUpdate(update.release!.version),
          onClick: _overlayOn ? _overlay.close : window.show,
        ),
        const TrayEntry.separator(),
      ],
      act(PlayerAction.playPause, p.showsPlaying ? l.trayPause : l.trayPlay),
      act(PlayerAction.nextVerse),
      act(PlayerAction.prevVerse),
      const TrayEntry.separator(),
      act(PlayerAction.nextSurah),
      act(PlayerAction.prevSurah),
      act(
        PlayerAction.cycleRepeat,
        l.playerRepeatState(repeatLabel(l, s.repeat)),
      ),
      TrayEntry.submenu(
        switch (sleep) {
          SleepAt() => l.traySleepOn,
          SleepAfterSurah() => l.traySleepEndOfSurah,
          null => l.sleepTooltip,
        },
        [
          TrayEntry(
            l.sleepEndOfSurah,
            checked: sleep is SleepAfterSurah,
            onClick: _sleep.afterSurah,
          ),
          for (final m in SleepButton.minutes)
            TrayEntry(l.sleepMinutes(m), onClick: () => _sleep.inMinutes(m)),
          if (sleep != null) TrayEntry(l.sleepTurnOff, onClick: _sleep.cancel),
        ],
      ),
      const TrayEntry.separator(),
      TrayEntry(l.trayShow, onClick: _overlayOn ? _overlay.close : window.show),
      TrayEntry(
        l.playerActionToggleOverlay,
        checked: overlay != OverlayMode.off,
        onClick: _overlay.toggle,
      ),
      if (overlay != OverlayMode.off)
        TrayEntry(
          [
            l.trayLockOverlay,
            ?boundChord(s.shortcuts, PlayerAction.toggleOverlayLock),
          ].join('   '),
          checked: overlay == OverlayMode.locked,
          onClick: _overlay.toggleLock,
        )
      else if (s.mini)
        TrayEntry(
          [
            l.trayLockMini,
            ?boundChord(s.shortcuts, PlayerAction.toggleOverlayLock),
          ].join('   '),
          checked: container.read(miniLockProvider),
          onClick: container.read(miniLockProvider.notifier).toggle,
        ),
      if (screens.length > 1)
        TrayEntry.submenu(l.trayOverlayOn, [
          for (final sc in screens)
            TrayEntry(
              screenLabel(l, sc),
              checked: s.overlayScreen == sc.id,
              onClick: () => _overlay.showOn(sc.id),
            ),
        ]),
      TrayEntry(
        l.trayMiniView,
        checked: s.mini,
        onClick: container.read(settingsProvider.notifier).toggleMini,
      ),
      TrayEntry(
        l.trayAlwaysOnTop,
        checked: s.alwaysOnTop,
        onClick: container.read(settingsProvider.notifier).toggleAlwaysOnTop,
      ),
      const TrayEntry.separator(),
      TrayEntry(l.trayQuit, onClick: _quit),
    ]);
    await _refreshTooltip();
  }

  /// Looks done at once: the sound stops and the window and the tray icon
  /// go first, then the rest shuts down out of sight. Closing the audio
  /// engine or the system media controls could take a few seconds (the
  /// window lingered meanwhile), so each step gets at most two.
  /// Quits Tilawa the way the tray's Quit does (an update starting quits
  /// through here too).
  Future<void> quit() => _quit();

  Future<void> _quit() async {
    if (_quitting) return;
    _quitting = true;
    _exitListener?.dispose();
    _updateStart?.cancel();
    _updateEvery?.cancel();
    if (_overlayOn) await _bounded(_saveOverlayPlacement);
    await _bounded(engine.pause);
    // A download in progress keeps its bytes for next time.
    await _bounded(container.read(selfUpdaterProvider).cancel);
    window.visible.removeListener(_syncAwake);
    await _bounded(() => _awake.set(false));
    await _bounded(window.hide);
    await _bounded(_tray.destroy);
    final saved = container.read(settingsProvider.notifier).flush();
    await _bounded(() => saved);
    await _bounded(hotkeys.dispose);
    await _bounded(media.dispose);
    await _bounded(engine.dispose);
    container.dispose();
    // Closing the window on Linux can abort in Flutter's renderer teardown
    // (process_exit.dart), so end here instead. _exit would cut a settings
    // write short (the file is rewritten in place): give a slow disk longer
    // than one step, never forever, or an update would wait on it.
    if (Platform.isLinux) {
      await saved
          .timeout(const Duration(seconds: 10))
          .then((_) {}, onError: (_) {});
      exitNow(0);
    }
    await window.destroy();
  }

  /// One shutdown step: at most two seconds, and a failure doesn't stop
  /// the ones after it.
  static Future<void> _bounded(Future<void> Function() step) async {
    try {
      await step().timeout(const Duration(seconds: 2));
    } on Object catch (e) {
      if (kDebugMode) debugPrint('[quit] $e');
    }
  }
}
