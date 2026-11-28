import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tilawa/core/platform/audio_engine.dart';
import 'package:tilawa/core/platform/hotkey_service.dart';
import 'package:tilawa/core/platform/update_installer.dart';
import 'package:tilawa/core/platform/window_service.dart';
import 'package:tilawa/domain/repositories/repositories.dart';

/// Seams bound to real implementations in `bootstrap/` and to fakes in
/// tests. Typed with the domain contract where one exists.
Never _unbound(String name) =>
    throw UnimplementedError('$name is bound in bootstrap/bootstrap.dart');

final quranRepositoryProvider = Provider<QuranRepository>(
  (ref) => _unbound('quranRepositoryProvider'),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => _unbound('settingsRepositoryProvider'),
);

final audioEngineProvider = Provider<AudioEngine>(
  (ref) => _unbound('audioEngineProvider'),
);

final windowServiceProvider = Provider<WindowService>(
  (ref) => _unbound('windowServiceProvider'),
);

final hotkeyServiceProvider = Provider<HotkeyService>(
  (ref) => _unbound('hotkeyServiceProvider'),
);

final updateRepositoryProvider = Provider<UpdateRepository>(
  (ref) => _unbound('updateRepositoryProvider'),
);

final updateInstallerProvider = Provider<UpdateInstaller>(
  (ref) => _unbound('updateInstallerProvider'),
);
