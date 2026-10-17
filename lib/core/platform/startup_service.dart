import 'dart:io';

import 'package:launch_at_startup/launch_at_startup.dart';

/// Starting Tilawa when the user signs in: a value under
/// `HKCU\...\CurrentVersion\Run` on Windows, a LaunchAgent on macOS, an
/// autostart .desktop file on Linux. Launched that way, the app passes
/// [flag] and starts quietly in the tray.
class StartupService {
  static const flag = '--autostart';

  /// Whether this run was started by Windows at sign-in.
  static bool launchedAtStartup(List<String> args) => args.contains(flag);

  void setup() => launchAtStartup.setup(
    appName: 'Tilawa',
    // Quoted on Windows, where the path can hold spaces and the registry
    // value is one command line. The other platforms pass it as is.
    appPath: Platform.isWindows
        ? '"${Platform.resolvedExecutable}"'
        : Platform.resolvedExecutable,
    args: const [flag],
  );

  /// Whether Windows will start Tilawa at sign-in now: our entry exists
  /// and isn't switched off in Task Manager's Startup tab.
  Future<bool> isEnabled() async {
    try {
      return await launchAtStartup.isEnabled();
    } catch (_) {
      return false;
    }
  }

  /// Makes the registry match [on]. Also refreshes the stored path, so an
  /// update installed elsewhere keeps starting. Failures (a locked-down
  /// registry) leave things as they were.
  Future<void> apply(bool on) async {
    try {
      if (on) {
        await launchAtStartup.enable();
      } else if (await launchAtStartup.isEnabled()) {
        await launchAtStartup.disable();
      }
    } catch (_) {}
  }
}
