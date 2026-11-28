import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tilawa/core/errors/failure.dart';
import 'package:tilawa/core/platform/update_installer.dart';
import 'package:tilawa/domain/entities/app_release.dart';
import 'package:tilawa/domain/entities/app_settings.dart';
import 'package:tilawa/domain/repositories/repositories.dart';
import 'package:tilawa/presentation/l10n/l10n.dart';
import 'package:tilawa/presentation/providers/app_providers.dart';
import 'package:tilawa/presentation/settings/providers/settings_controller.dart';
import 'package:tilawa/presentation/updates/update_controller.dart';
import 'package:tilawa/presentation/updates/widgets/update_banner.dart';

/// The updater only ever offers: the user picks Update, Later or Skip, and
/// an installer runs only after its SHA-256 matched the release's list.
void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  final exeSum = 'e' * 64;
  AppRelease release({String version = '1.0.1', bool sums = true}) =>
      AppRelease(
        version: version,
        pageUrl: 'https://github.com/kiritexs/tilawa/releases/tag/v$version',
        notes: '',
        assets: [
          ReleaseAsset(
            name: 'Tilawa-Setup-$version.exe',
            url: 'https://x/Tilawa-Setup-$version.exe',
            size: 10,
          ),
          if (sums)
            const ReleaseAsset(
              name: 'SHA256SUMS.txt',
              url: 'https://x/SHA256SUMS.txt',
              size: 1,
            ),
        ],
      );

  late _Repo repo;
  late _Installer installer;
  late _MemSettings settings;

  ProviderContainer make({UpdatePlatform platform = UpdatePlatform.windows}) =>
      ProviderContainer.test(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(settings),
          updateRepositoryProvider.overrideWithValue(repo),
          updateInstallerProvider.overrideWithValue(installer),
          updatePlatformProvider.overrideWithValue(platform),
        ],
      );

  setUp(() {
    repo = _Repo()..sums = '$exeSum  Tilawa-Setup-1.0.1.exe\n';
    installer = _Installer();
    settings = _MemSettings(const AppSettings());
  });

  test('a newer release is offered, and the check remembered', () async {
    final c = make();
    repo.release = release();
    await c.read(updateProvider.notifier).check();
    final u = c.read(updateProvider);
    expect(u.stage, UpdateStage.available);
    expect(u.notice, isTrue);
    expect(u.release!.version, '1.0.1');
    expect(c.read(settingsProvider).lastUpdateCheck, isPositive);
  });

  test('the same version is up to date, with no notice', () async {
    final c = make();
    repo.release = release(version: '1.0.0');
    await c.read(updateProvider.notifier).check();
    expect(c.read(updateProvider).stage, UpdateStage.upToDate);
    expect(c.read(updateProvider).notice, isFalse);
  });

  test('Later hides the notice until the next check', () async {
    final c = make();
    repo.release = release();
    final updates = c.read(updateProvider.notifier);
    await updates.check();
    updates.later();
    expect(c.read(updateProvider).notice, isFalse);
    await updates.check();
    expect(c.read(updateProvider).notice, isTrue);
  });

  test('Skip is remembered; a manual check still shows it', () async {
    final c = make();
    repo.release = release();
    final updates = c.read(updateProvider.notifier);
    await updates.check();
    updates.skip();
    expect(c.read(settingsProvider).skippedUpdate, '1.0.1');
    expect(c.read(updateProvider).notice, isFalse);
    await updates.check();
    expect(c.read(updateProvider).notice, isFalse, reason: 'daily check');
    await updates.check(manual: true);
    expect(c.read(updateProvider).notice, isTrue, reason: 'asked for it');
  });

  test('offline: the daily check stays silent, a manual one says so', () async {
    final c = make();
    repo.error = const UnreachableFailure();
    final updates = c.read(updateProvider.notifier);
    await updates.check();
    expect(c.read(updateProvider).stage, UpdateStage.idle);
    expect(c.read(updateProvider).problem, isNull);
    await updates.check(manual: true);
    expect(c.read(updateProvider).stage, UpdateStage.failed);
    expect(c.read(updateProvider).problem, UpdateProblem.offline);
  });

  test('Update on Windows checks the SHA-256, then runs the setup', () async {
    final c = make();
    repo.release = release();
    final updates = c.read(updateProvider.notifier);
    await updates.check();
    await updates.update();
    expect(installer.expected, exeSum);
    expect(installer.ran, ['Tilawa-Setup-1.0.1.exe']);
    expect(c.read(updateProvider).problem, isNull);
  });

  test('without a checksum list, nothing runs', () async {
    final c = make();
    repo.release = release(sums: false);
    final updates = c.read(updateProvider.notifier);
    await updates.check();
    await updates.update();
    expect(installer.ran, isEmpty);
    expect(c.read(updateProvider).problem, UpdateProblem.unverified);
  });

  test('a download that doesn\'t match its checksum never runs', () async {
    final c = make();
    repo.release = release();
    installer.mismatch = true;
    final updates = c.read(updateProvider.notifier);
    await updates.check();
    await updates.update();
    expect(installer.ran, isEmpty);
    expect(c.read(updateProvider).stage, UpdateStage.failed);
    expect(c.read(updateProvider).problem, UpdateProblem.unverified);
  });

  test(
    "a release with only another system's installer isn't offered",
    () async {
      final c = make(platform: UpdatePlatform.macos);
      repo.release = release(); // Windows setup only
      await c.read(updateProvider.notifier).check(manual: true);
      expect(c.read(updateProvider).stage, UpdateStage.upToDate);
      expect(c.read(updateProvider).notice, isFalse);
    },
  );

  test('on Linux, Update opens the release page', () async {
    final c = make(platform: UpdatePlatform.linux);
    repo.release = AppRelease(
      version: '1.0.1',
      pageUrl: release().pageUrl,
      notes: '',
      assets: const [
        ReleaseAsset(
          name: 'tilawa-1.0.1-linux-x64.tar.gz',
          url: 'https://x/tilawa-1.0.1-linux-x64.tar.gz',
          size: 10,
        ),
      ],
    );
    final updates = c.read(updateProvider.notifier);
    await updates.check();
    await updates.update();
    expect(installer.ran, isEmpty);
    expect(installer.opened, [release().pageUrl]);
  });

  testWidgets('the banner shows only while an update is on offer', (
    tester,
  ) async {
    final c = make();
    addTearDown(c.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: UpdateBanner()),
        ),
      ),
    );
    expect(find.text('Update'), findsNothing);

    repo.release = release();
    await tester.runAsync(() => c.read(updateProvider.notifier).check());
    await tester.pumpAndSettle();
    expect(find.text('Tilawa 1.0.1 is available'), findsOneWidget);
    expect(find.text('Update'), findsOneWidget);

    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();
    expect(find.text('Tilawa 1.0.1 is available'), findsNothing);
  });
}

class _Repo implements UpdateRepository {
  AppRelease? release;
  Object? error;
  String sums = '';

  @override
  Future<List<AppRelease>> releases() async {
    if (error case final e?) throw e;
    return [?release];
  }

  @override
  Future<String> text(String url) async => sums;

  @override
  Stream<List<int>> download(String url, {void Function(int total)? onTotal}) =>
      Stream.value(const [1, 2, 3]);
}

/// Saves nothing and runs nothing: records what it was asked.
class _Installer extends UpdateInstaller {
  final ran = <String>[];
  final opened = <String>[];
  String? expected;
  bool mismatch = false;

  @override
  Future<String> appVersion() async => '1.0.0';

  @override
  Future<File> save(
    Stream<List<int>> bytes,
    String fileName, {
    required String expectedSha256,
    void Function(int received)? onReceived,
  }) async {
    await bytes.drain<void>();
    expected = expectedSha256;
    if (mismatch) throw ChecksumMismatch(fileName);
    onReceived?.call(10);
    return File(fileName);
  }

  @override
  Future<void> run(File installer) async => ran.add(installer.path);

  @override
  Future<void> openPage(String url) async => opened.add(url);
}

class _MemSettings implements SettingsRepository {
  _MemSettings(this.s);
  AppSettings s;
  @override
  AppSettings load() => s;
  @override
  Future<void> save(AppSettings settings) async => s = settings;
}
