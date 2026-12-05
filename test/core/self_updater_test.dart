import 'dart:io';

import 'package:app_self_update/app_self_update.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:tilawa/core/platform/self_updater.dart';

/// What Tilawa asks of the package on Update, on every system: an install
/// that can't replace itself gets the release page with nothing
/// downloaded; otherwise the checked file is installed, or handed to the
/// person after updates that didn't land.
void main() {
  // 'tilawa update' (13 bytes): what the fake download writes.
  const sha =
      '78ae31a6b80ecea091dddfc9581e20917e6d675810bda71eed75e164ad80c7d2';
  final file = UpdateFile(
    target: 'linux-x64',
    name: 'tilawa-1.1.1-linux-x64.tar.gz',
    url: Uri.parse('https://x/tilawa-1.1.1-linux-x64.tar.gz'),
    sha256: sha,
    size: 13,
  );
  final choice = UpdateChoice(
    UpdateRelease(
      version: '1.1.1',
      files: {'linux-x64': file},
      page: Uri.parse('https://github.com/kiritexs/tilawa/releases/tag/v1.1.1'),
    ),
    file,
  );

  late Directory folder;
  late _Installer installer;
  late _Downloader downloader;
  late List<List<String>> opened;
  late bool trusted;

  SelfUpdater make() => SelfUpdater(
    quit: () async {},
    create: (version) => AppSelfUpdate(
      source: _NoReleases(),
      appId: 'tilawa',
      publicKeys: const [],
      currentVersion: version,
      quit: () async {},
      installer: installer,
      downloader: downloader,
      verifier: _Verifier(() => trusted),
      folder: folder,
      manualInstaller: ManualInstaller(
        os: 'windows',
        installKind: InstallKind.portable,
        start: (exe, args) async => opened.add([exe, ...args]),
      ),
    ),
  );

  TestWidgetsFlutterBinding.ensureInitialized();
  PackageInfo.setMockInitialValues(
    appName: 'Tilawa',
    packageName: 'tilawa',
    version: '1.1.0',
    buildNumber: '2',
    buildSignature: '',
  );

  setUp(() {
    folder = Directory.systemTemp.createTempSync('tilawa_update_test');
    installer = _Installer();
    downloader = _Downloader();
    opened = [];
    trusted = true;
  });
  tearDown(() => folder.deleteSync(recursive: true));

  test('an install that can\'t update itself: the page, no download', () async {
    installer.ready = const InstallUnsupported(
      'managed by the package manager',
    );
    final start = await make().update(choice);
    expect(start, InstallStart.handedToPerson);
    expect(downloader.calls, 0);
    expect(installer.installed, isEmpty);
    expect(opened, [
      ['explorer', 'https://github.com/kiritexs/tilawa/releases/tag/v1.1.1'],
    ]);
  });

  test('otherwise the checked download is installed', () async {
    final start = await make().update(choice);
    expect(start, InstallStart.quitting);
    expect(downloader.calls, 1);
    expect(installer.installed, ['tilawa-1.1.1-linux-x64.tar.gz']);
    expect(opened, isEmpty);
  });

  test(
    'after updates that didn\'t land, the file goes to the person',
    () async {
      final start = await make().update(choice, byHand: true);
      expect(start, InstallStart.handedToPerson);
      expect(installer.installed, isEmpty);
      expect(opened.single.first, 'explorer');
      expect(opened.single.last, endsWith('tilawa-1.1.1-linux-x64.tar.gz'));
    },
  );

  test('an untrusted release fails before any download', () async {
    trusted = false;
    await expectLater(
      make().update(choice),
      throwsA(
        isA<UpdateFailure>().having(
          (e) => e.stage,
          'stage',
          UpdateStage.signature,
        ),
      ),
    );
    expect(downloader.calls, 0);
    expect(installer.installed, isEmpty);
  });

  test('with no trusted key a check fails, never "up to date"', () async {
    final updater = SelfUpdater(quit: () async {}, publicKeys: const []);
    await expectLater(updater.check(), throwsA(isA<UpdatesOff>()));
  });
}

class _NoReleases implements ReleaseSource {
  @override
  Future<List<ReleaseListing>> list() async => const [];
}

class _Verifier implements ReleaseVerifier {
  _Verifier(this.trusted);
  final bool Function() trusted;
  @override
  Future<bool> verify(UpdateRelease release, UpdateFile file) async =>
      trusted();
}

/// Writes the 13 test bytes where it's asked to.
class _Downloader implements ReleaseDownloader {
  var calls = 0;
  @override
  Future<DownloadAttempt> download({
    required Uri url,
    required String path,
    required int expectedSize,
    required String expectedSha256,
    List<Uri> mirrors = const [],
    void Function(int got, int total)? onProgress,
  }) async {
    calls++;
    await File(path).writeAsString('tilawa update');
    return const DownloadAttempt(DownloadEnd.completed);
  }

  @override
  Future<void> cancelAll() async {}
}

/// Ready unless told otherwise; records what it installed.
class _Installer implements UpdateInstaller {
  InstallReadiness ready = const InstallReady();
  final installed = <String>[];

  @override
  Future<InstallReadiness> readiness() async => ready;

  @override
  Future<bool> openSettings() async => false;

  @override
  Future<InstallStart> install(
    File file,
    UpdateFile entry, {
    InstallMode mode = InstallMode.now,
  }) async {
    installed.add(entry.name);
    return InstallStart.quitting;
  }

  @override
  Future<bool> reopenPending() async => false;

  @override
  Stream<InstallResult> get results => const Stream.empty();

  @override
  Future<void> confirmStarted() async {}
}
