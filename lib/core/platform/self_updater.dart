import 'dart:io';

import 'package:app_self_update/app_self_update.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:tilawa/core/network/update_test_server.dart';
import 'package:tilawa/core/platform/release_keys.dart';

/// Tilawa's updater on `app_self_update`: finds a newer release on GitHub
/// with a file signed for this computer, downloads it with resume, checks
/// its signature, size and SHA-256, and hands it over:
/// - Windows (installed by Tilawa's setup, for this user): the setup runs
///   silently, Tilawa quits, and the setup reopens it;
/// - macOS, or a Windows copy the setup didn't install: the checked file
///   opens for the person (the .dmg, or the setup with its wizard);
/// - Linux: the release page opens, with nothing downloaded.
///
/// Never installs by itself: [update] runs only when the person chose it.
class SelfUpdater {
  SelfUpdater({
    required this._quit,
    List<String>? publicKeys,
    HttpClientFactory? clientFactory,
  }) : _keys = publicKeys ?? trustedReleaseKeys(),
       _clientFactory = clientFactory ?? updateTestClientFactory();

  final Future<void> Function() _quit;
  final List<String> _keys;
  final HttpClientFactory? _clientFactory;

  static const owner = 'kiritexs';
  static const repo = 'tilawa';
  static const appId = 'tilawa';

  Future<AppSelfUpdate?>? _updater;

  /// The running app's version, from the build ("1.1.0").
  Future<String> appVersion() async =>
      (await PackageInfo.fromPlatform()).version;

  /// Built once; null when no trusted key is valid (nothing is trusted, so
  /// nothing is offered).
  Future<AppSelfUpdate?> _get() => _updater ??= _build();

  Future<AppSelfUpdate?> _build() async {
    final version = await appVersion();
    final factory = _clientFactory;
    try {
      return AppSelfUpdate.github(
        owner: owner,
        repo: repo,
        appId: appId,
        publicKeys: _keys,
        currentVersion: version,
        quit: _quit,
        // The release list and the downloads alike (a test build's server).
        clientFactory: factory,
        // installer/tilawa.iss: /UPDATE reopens Tilawa after a silent
        // install, unless /NORELAUNCH says not to.
        windowsSwitches: const ['/UPDATE'],
        windowsUnattendedSwitches: const ['/NORELAUNCH'],
        log: _log,
      );
    } on Object catch (e) {
      _log('updates are off: $e');
      return null;
    }
  }

  /// Once, early at start: whether the last update landed. Null when
  /// updates are off.
  Future<StartCheck?> confirmStart() async {
    final updater = await _get();
    if (updater == null) return null;
    final check = await updater.confirmStart();
    _log(switch (check) {
      StartInstalled(:final version) => 'start: $version installed',
      StartFailed(:final pending) =>
        'start: ${pending.version} not installed '
            '(${pending.attempts} attempts)',
      StartNothing() => 'start: no update pending',
    });
    return check;
  }

  /// The newest release to offer, or null: up to date, or nothing signed
  /// for this computer. [skipped] is never offered. Throws [UpdateFailure]
  /// at [UpdateStage.check] when GitHub can't be read (offline, rate
  /// limited, an error answer).
  Future<UpdateChoice?> check({String? skipped}) async {
    try {
      return await (await _get())?.check(skipped: skipped);
    } on UpdateFailure catch (e) {
      _log('check failed: $e');
      rethrow;
    }
  }

  /// Updates to [choice], once the person chose it. [byHand] hands the
  /// checked file to the person instead of installing it (after an install
  /// that didn't land twice). Throws [UpdateFailure].
  Future<InstallStart> update(
    UpdateChoice choice, {
    bool byHand = false,
    void Function(int got, int total)? onProgress,
  }) async {
    final updater = await _get();
    if (updater == null) {
      throw const UpdateFailure(UpdateStage.signature, 'no trusted key');
    }
    try {
      if (Platform.isLinux) return await updater.openManually(choice);
      final file = await updater.download(choice, onProgress: onProgress);
      if (byHand || !(await updater.readiness()).isReady) {
        return await updater.openManually(choice, file);
      }
      return await updater.install(choice, file);
    } on UpdateFailure catch (e) {
      _log('failed at ${e.stage.name}: ${e.reason}');
      rethrow;
    }
  }

  /// Keeps a download's bytes for next time; called while quitting.
  Future<void> cancel() async => (await _updater)?.cancel();

  /// Opens [url] (the release page) in the default browser.
  Future<void> openPage(String url) async {
    final (exe, args) = Platform.isWindows
        ? ('explorer.exe', [url])
        : Platform.isMacOS
        ? ('open', [url])
        : ('xdg-open', [url]);
    await Process.start(exe, args, mode: ProcessStartMode.detached);
  }

  void _log(String message) {
    if (kDebugMode) debugPrint('[update] $message');
    if (updateTestServer.isEmpty) return;
    final line = '${DateTime.now().toIso8601String()} $message\n';
    // One write after another: overlapping appends can lose a line.
    _logWrites = _logWrites.then((_) => _logToFile(line));
  }

  Future<void> _logWrites = Future.value();

  // Test builds only: a log beside the updates folder, read by the
  // device test (documents/setup.md, "Testing an update").
  static Future<void> _logToFile(String line) async {
    try {
      final dir = await getApplicationSupportDirectory();
      await File('${dir.path}${Platform.pathSeparator}update-test-log.txt')
          .writeAsString(line, mode: FileMode.append, flush: true);
    } on Object {
      // A log must never stop an update.
    }
  }
}
