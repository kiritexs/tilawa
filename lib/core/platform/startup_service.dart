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

  final _linux = Platform.isLinux ? _LinuxAutostart() : null;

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
      return _linux?.isEnabled() ?? await launchAtStartup.isEnabled();
    } catch (_) {
      return false;
    }
  }

  /// Makes the registry match [on]. Also refreshes the stored path, so an
  /// update installed elsewhere keeps starting. Failures (a locked-down
  /// registry) leave things as they were.
  Future<void> apply(bool on) async {
    try {
      if (_linux case final linux?) {
        on ? linux.enable() : linux.disable();
      } else if (on) {
        await launchAtStartup.enable();
      } else if (await launchAtStartup.isEnabled()) {
        await launchAtStartup.disable();
      }
    } catch (_) {}
  }
}

/// Linux's autostart entry, written here rather than by launch_at_startup,
/// which only checks that the file exists (so an entry switched off with
/// `Hidden=true`, as desktop settings do, was switched back on at every
/// launch), ignores `XDG_CONFIG_HOME` and leaves `Exec` unquoted.
class _LinuxAutostart {
  File get _file {
    final env = Platform.environment;
    final xdg = env['XDG_CONFIG_HOME'] ?? '';
    final config = xdg.isNotEmpty ? xdg : '${env['HOME']}/.config';
    // The name launch_at_startup used, so an existing entry is found.
    return File('$config/autostart/Tilawa.desktop');
  }

  bool isEnabled() {
    final file = _file;
    if (!file.existsSync()) return false;
    final lines = {
      for (final l in file.readAsLinesSync())
        l.replaceAll(' ', '').toLowerCase(),
    };
    return !lines.contains('hidden=true') &&
        !lines.contains('x-gnome-autostart-enabled=false');
  }

  void enable() {
    final exe = Platform.resolvedExecutable;
    // Desktop entries quote Exec arguments with "..." and escape \ " ` $.
    final quoted =
        '"${exe.replaceAllMapped(RegExp(r'[\\"`$]'), (m) => '\\${m[0]}')}"';
    final file = _file..parent.createSync(recursive: true);
    file.writeAsStringSync(
      '[Desktop Entry]\n'
      'Type=Application\n'
      'Name=Tilawa\n'
      'Exec=$quoted ${StartupService.flag}\n'
      'Icon=${File(exe).parent.path}/tilawa.png\n'
      'Terminal=false\n'
      'X-GNOME-Autostart-enabled=true\n',
    );
  }

  void disable() {
    final file = _file;
    if (file.existsSync()) file.deleteSync();
  }
}
