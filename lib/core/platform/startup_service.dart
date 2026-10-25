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

  /// Linux and macOS: Tilawa's own entry (see the classes below); Windows
  /// keeps launch_at_startup's registry value.
  final _own = Platform.isLinux
      ? _LinuxAutostart()
      : Platform.isMacOS
      ? _MacLaunchAgent()
      : null;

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
      return _own?.isEnabled() ?? await launchAtStartup.isEnabled();
    } catch (_) {
      return false;
    }
  }

  /// Makes the registry match [on]. Also refreshes the stored path, so an
  /// update installed elsewhere keeps starting. Failures (a locked-down
  /// registry) leave things as they were.
  Future<void> apply(bool on) async {
    try {
      if (_own case final own?) {
        on ? own.enable() : own.disable();
      } else if (on) {
        await launchAtStartup.enable();
      } else if (await launchAtStartup.isEnabled()) {
        await launchAtStartup.disable();
      }
    } catch (_) {}
  }
}

/// A start-at-sign-in entry Tilawa writes itself.
abstract interface class _OwnAutostart {
  bool isEnabled();
  void enable();
  void disable();
}

/// Linux's autostart entry, written here rather than by launch_at_startup,
/// which only checks that the file exists (so an entry switched off with
/// `Hidden=true`, as desktop settings do, was switched back on at every
/// launch), ignores `XDG_CONFIG_HOME` and leaves `Exec` unquoted.
class _LinuxAutostart implements _OwnAutostart {
  File get _file {
    final env = Platform.environment;
    final xdg = env['XDG_CONFIG_HOME'] ?? '';
    final config = xdg.isNotEmpty ? xdg : '${env['HOME']}/.config';
    // The name launch_at_startup used, so an existing entry is found.
    return File('$config/autostart/Tilawa.desktop');
  }

  @override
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

  @override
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

  @override
  void disable() {
    final file = _file;
    if (file.existsSync()) file.deleteSync();
  }
}

/// macOS: a LaunchAgent in `~/Library/LaunchAgents`. launch_at_startup has
/// no native side on macOS (its README has the app implement a channel with
/// a Swift package), so nothing was ever registered. The agent opens the
/// app with [StartupService.flag], so a start at login stays in the menu
/// bar.
class _MacLaunchAgent implements _OwnAutostart {
  static const _label = 'com.kiritex.tilawa';

  File get _file => File(
    '${Platform.environment['HOME']}/Library/LaunchAgents/$_label.plist',
  );

  /// Tilawa.app, from `…/Tilawa.app/Contents/MacOS/Tilawa`.
  String get _bundle =>
      File(Platform.resolvedExecutable).parent.parent.parent.path;

  @override
  bool isEnabled() => _file.existsSync();

  @override
  void enable() {
    final bundle = _bundle;
    // Started from the disk image, or from a download macOS runs from a
    // temporary copy (App Translocation), the path is gone after: register
    // only once Tilawa is in Applications.
    if (bundle.startsWith('/Volumes/') ||
        bundle.contains('/AppTranslocation/')) {
      throw StateError('Move Tilawa to Applications first');
    }
    String xml(String s) => s
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;');
    final file = _file..parent.createSync(recursive: true);
    file.writeAsStringSync('''
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$_label</string>
  <key>ProgramArguments</key>
  <array>
    <string>/usr/bin/open</string>
    <string>-a</string>
    <string>${xml(bundle)}</string>
    <string>--args</string>
    <string>${StartupService.flag}</string>
  </array>
  <key>RunAtLoad</key><true/>
  <key>LimitLoadToSessionType</key><string>Aqua</string>
</dict>
</plist>
''');
  }

  @override
  void disable() {
    final file = _file;
    if (file.existsSync()) file.deleteSync();
  }
}
