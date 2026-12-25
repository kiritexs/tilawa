import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tilawa/bootstrap/desktop_wiring.dart';
import 'package:tilawa/core/network/api_client.dart';
import 'package:tilawa/core/network/mp3_probe.dart';
import 'package:tilawa/core/platform/audio_engine.dart';
import 'package:tilawa/core/platform/hotkey_service.dart';
import 'package:tilawa/core/platform/media_controls_service.dart';
import 'package:tilawa/core/platform/self_updater.dart';
import 'package:tilawa/core/platform/startup_service.dart';
import 'package:tilawa/core/platform/window_service.dart';
import 'package:tilawa/core/storage/key_value_store.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/data/datasources/local/local_timings_source.dart';
import 'package:tilawa/data/datasources/remote/qul_remote_data_source.dart';
import 'package:tilawa/data/datasources/remote/quran_remote_data_source.dart';
import 'package:tilawa/data/repositories/quran_repository_impl.dart';
import 'package:tilawa/data/repositories/settings_repository_impl.dart';
import 'package:tilawa/presentation/providers/app_providers.dart';

/// The composition root: builds every long-lived object once, in order,
/// and binds the provider seams. Nothing else constructs services.
class Bootstrap {
  Bootstrap._(this.container);

  final ProviderContainer container;

  static Future<Bootstrap> start([List<String> args = const []]) async {
    WidgetsFlutterBinding.ensureInitialized();
    MediaKitAudioEngine.ensureInitialized();

    // 1. Storage first: the window's size depends on the saved settings.
    final store = await KeyValueStore.open();
    final settingsRepo = SettingsRepositoryImpl(store);
    final initial = settingsRepo.load();

    // 2. Window, sized and pinned as the user left it. Started by Windows
    // at sign-in: stay in the tray until called.
    final window = WindowService();
    await window.init(
      mini: initial.mini,
      alwaysOnTop: initial.alwaysOnTop,
      background: TilawaColors.byId(initial.theme).background,
      show: !StartupService.launchedAtStartup(args),
    );
    final startup = StartupService()..setup();
    final media = MediaControlsService();
    await media.init();

    // 3. Data and audio.
    final api = ApiClient(baseUrl: 'https://api.quran.com/api/v4');
    final quranRepo = QuranRepositoryImpl(
      QuranRemoteDataSource(api),
      localTimings: _localTimings(),
      qul: QulRemoteDataSource(
        // It answers within a second (2026-12-25); quran.com stands in.
        ApiClient(
          baseUrl: 'https://qul.tarteel.ai/api/v1',
          timeout: const Duration(seconds: 8),
        ),
      ),
      evenBitrate: Mp3Probe().evenBitrate,
    );
    final engine = MediaKitAudioEngine();
    final hotkeys = HotkeyService();
    // An update installs through Tilawa's own quit (the tray's Quit), bound
    // once the desktop wiring exists.
    late final DesktopWiring wiring;
    final updater = SelfUpdater(quit: () => wiring.quit());

    final container = ProviderContainer(
      overrides: [
        settingsRepositoryProvider.overrideWithValue(settingsRepo),
        quranRepositoryProvider.overrideWithValue(quranRepo),
        audioEngineProvider.overrideWithValue(engine),
        windowServiceProvider.overrideWithValue(window),
        hotkeyServiceProvider.overrideWithValue(hotkeys),
        selfUpdaterProvider.overrideWithValue(updater),
      ],
    );

    // 4. Tray, global hotkeys, and the window following settings.
    wiring = DesktopWiring(
      container: container,
      window: window,
      hotkeys: hotkeys,
      engine: engine,
      startup: startup,
      media: media,
      updateTestNow: args.contains(DesktopWiring.updateTestNowArg),
    );
    await wiring.start();

    return Bootstrap._(container);
  }
}

/// Word timings made by the STT tool (`tool/stt`): the user's own in
/// `TILAWA_TIMINGS_DIR` or [userTimingsDir] (where `align.py` writes by
/// default), then the ones shipped in `assets/timings`.
LocalTimingsSource _localTimings() {
  final env = Platform.environment;
  final path = env['TILAWA_TIMINGS_DIR'] ?? userTimingsDir(env);
  final dir = path == null ? null : Directory(path);
  return LocalTimingsSource(
    dir: dir != null && dir.existsSync() ? dir : null,
    bundle: rootBundle.loadString,
  );
}

/// Where `tool/stt/align.py` writes by default on each platform, and so
/// where the app looks for timings made on this machine:
/// - Windows: `%APPDATA%\Tilawa\timings`
/// - macOS: `~/Library/Application Support/Tilawa/timings`
/// - Linux: `$XDG_DATA_HOME/tilawa/timings` (`~/.local/share/...`)
String? userTimingsDir(Map<String, String> env) {
  if (Platform.isWindows) {
    final appData = env['APPDATA'];
    return appData == null ? null : '$appData\\Tilawa\\timings';
  }
  final home = env['HOME'];
  if (home == null) return null;
  if (Platform.isMacOS) {
    return '$home/Library/Application Support/Tilawa/timings';
  }
  // Unset or empty both mean the default (XDG Base Directory spec).
  final xdg = env['XDG_DATA_HOME'] ?? '';
  final data = xdg.isNotEmpty ? xdg : '$home/.local/share';
  return '$data/tilawa/timings';
}
