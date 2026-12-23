import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:tilawa/presentation/l10n/l10n.dart';
import 'package:window_manager/window_manager.dart';

/// Shown when Tilawa can't start, instead of a process that runs on with
/// no window: on Linux it would also hold the app's single-instance name,
/// so every later launch would only bring up that empty window. Closing it
/// (or failing to show it) ends the process.
Future<void> showStartupError(Object error) async {
  try {
    await windowManager.ensureInitialized();
    // Closing ends the process; just closing the window would leave it
    // running windowless (on macOS, as a Dock icon with nothing behind it).
    windowManager.addListener(_QuitOnClose());
    await windowManager.setPreventClose(true);
    runApp(_StartupError(error: '$error'));
    await windowManager.setTitleBarStyle(TitleBarStyle.normal);
    await windowManager.setSize(const Size(480, 300));
    await windowManager.center();
    await windowManager.show();
    await windowManager.focus();
  } catch (_) {
    stderr.writeln('Tilawa could not start: $error');
    exit(1);
  }
}

class _QuitOnClose with WindowListener {
  @override
  void onWindowClose() => exit(1);
}

class _StartupError extends StatelessWidget {
  const _StartupError({required this.error});

  final String error;

  /// libmpv plays the audio; on Linux it comes from the system.
  bool get _missingMpv =>
      Platform.isLinux && error.toLowerCase().contains('mpv');

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(brightness: Brightness.dark),
    // The settings may be what failed: the system's language, then.
    locale: resolveLocale(''),
    localizationsDelegates: appLocalizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Builder(builder: _window),
  );

  Widget _window(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l.startErrorTitle,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            if (_missingMpv) ...[
              Text(l.startErrorMpv),
              const SelectableText(
                '  Arch / CachyOS:  sudo pacman -S mpv\n'
                '  Debian / Ubuntu: sudo apt install libmpv2\n'
                '  Fedora:          sudo dnf install mpv-libs',
                textDirection: TextDirection.ltr,
              ),
              const SizedBox(height: 12),
            ],
            Expanded(
              child: SingleChildScrollView(
                child: SelectableText(
                  error,
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(fontSize: 12, color: Colors.white70),
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () =>
                      Clipboard.setData(ClipboardData(text: error)),
                  child: Text(l.startErrorCopy),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () => exit(1),
                  child: Text(l.startErrorQuit),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
