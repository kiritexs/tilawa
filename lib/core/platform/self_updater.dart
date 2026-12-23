import 'dart:io';

import 'package:app_self_update/app_self_update.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:tilawa/core/network/update_test_server.dart';
import 'package:tilawa/core/platform/release_keys.dart';

/// Tilawa's updater on `app_self_update`: finds a newer release on GitHub
/// with a file signed for this computer, downloads it with resume, checks
/// its signature, size and SHA-256, and installs it, Tilawa quitting
/// through its own Quit and reopening on the new version:
/// - Windows (installed by Tilawa's setup, for this user): the setup runs
///   silently;
/// - Linux (installed by install.sh, `~/.local/share/tilawa/app`): the
///   tarball is unpacked beside the folder and swapped in after the quit;
/// - macOS (`Tilawa.app` the person can write, not translocated): the app
///   in the .dmg is copied beside it and swapped in after the quit.
///
/// An install that can't replace itself opens the release page instead,
/// with nothing downloaded. A Windows copy the setup didn't install (a build
/// folder) gets the checked setup with its wizard.
///
/// Never installs by itself: [update] runs only when the person chose it,
/// and never as the session ends.
class SelfUpdater {
  SelfUpdater({
    required this._quit,
    List<String>? publicKeys,
    HttpClientFactory? clientFactory,
    @visibleForTesting this._create,
  }) : _keys = publicKeys ?? trustedReleaseKeys(),
       _clientFactory = clientFactory ?? updateTestClientFactory();

  final Future<void> Function() _quit;
  final List<String> _keys;
  final HttpClientFactory? _clientFactory;
  final AppSelfUpdate Function(String version)? _create;

  static const owner = 'kiritexs';
  static const repo = 'tilawa';
  static const appId = 'tilawa';

  /// Tilawa's list of releases, for a link that works whatever the updater
  /// found: built from [owner] and [repo] only, never from release data
  /// (the address `AppSelfUpdate.releasesPage` gives).
  static final releasesPage = Uri.https('github.com', '/$owner/$repo/releases');

  /// The newest version the last [check] passed over because no trusted
  /// key verifies it (a wrong key in this build, or a tampered release),
  /// or null. Never offered, and its page never opened.
  String? get unverifiedVersion => _unverified;
  String? _unverified;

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
    if (_create case final create?) return create(version);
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
  /// limited, an error answer), and [UpdatesOff] when no key is trusted:
  /// nothing could ever be installed, so it's never "up to date".
  Future<UpdateChoice?> check({String? skipped}) async {
    final updater = await _get();
    if (updater == null) throw const UpdatesOff();
    try {
      final choice = await updater.check(skipped: skipped);
      _unverified = updater.unverifiedVersion;
      if (_unverified case final v?) _log('passed over $v: not verified');
      return choice;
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
      // An install this copy can't replace (a package manager's, a store's,
      // an app macOS runs from a read-only copy): the release page, with
      // nothing downloaded.
      if (await updater.readiness() case InstallUnsupported(:final reason)) {
        _log('install unsupported ($reason): opening the release page');
        return await updater.openManually(choice);
      }
      final file = await updater.download(choice, onProgress: onProgress);
      if (byHand) return await updater.openManually(choice, file);
      return await updater.install(choice, file);
    } on UpdateFailure catch (e) {
      _log('failed at ${e.stage.name}: ${e.reason}');
      rethrow;
    }
  }

  /// Test builds only: whether a test asked for an update at this start by
  /// leaving `update-test-now` in the support folder (taken away here). A
  /// file, not only an argument: macOS drops a launch's arguments when it
  /// opens an app itself (after "Open Anyway").
  Future<bool> takeTestTrigger() async {
    if (updateTestServer.isEmpty) return false;
    try {
      final dir = await getApplicationSupportDirectory();
      final trigger = File(
        '${dir.path}${Platform.pathSeparator}update-test-now',
      );
      if (!await trigger.exists()) return false;
      await trigger.delete();
      return true;
    } on Object {
      return false;
    }
  }

  /// Keeps a download's bytes for next time; called while quitting.
  Future<void> cancel() async => (await _updater)?.cancel();

  /// Opens [url] (the release page) in the default browser.
  /// Opens [releasesPage].
  Future<void> openReleasesPage() => openPage(releasesPage.toString());

  /// Opens [url] in the browser. Without one (`xdg-open` missing) nothing
  /// opens; the click that asked has nowhere to report an error.
  Future<void> openPage(String url) async {
    final (exe, args) = Platform.isWindows
        ? ('explorer.exe', [url])
        : Platform.isMacOS
        ? ('open', [url])
        : ('xdg-open', [url]);
    try {
      await Process.start(exe, args, mode: ProcessStartMode.detached);
    } on ProcessException catch (e) {
      _log('could not open $url: ${e.message}');
    }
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

/// No trusted release key is valid (`release_keys.dart`), so the updater
/// can't run.
class UpdatesOff implements Exception {
  const UpdatesOff();

  @override
  String toString() => 'updates are off: no trusted release key';
}
