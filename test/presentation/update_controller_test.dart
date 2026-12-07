import 'package:app_self_update/app_self_update.dart' as su;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tilawa/core/platform/self_updater.dart';
import 'package:tilawa/domain/entities/app_settings.dart';
import 'package:tilawa/domain/repositories/repositories.dart';
import 'package:tilawa/presentation/l10n/l10n.dart';
import 'package:tilawa/presentation/providers/app_providers.dart';
import 'package:tilawa/presentation/settings/providers/settings_controller.dart';
import 'package:tilawa/presentation/updates/update_controller.dart';
import 'package:tilawa/presentation/updates/widgets/update_banner.dart';

/// The updater only ever offers: the user picks Update, Later or Skip.
/// Which release, its signature and its file are app_self_update's; here,
/// what Tilawa shows and asks for.
void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  su.UpdateChoice choice([String version = '1.0.1']) {
    final file = su.UpdateFile(
      target: 'windows-x64',
      name: 'Tilawa-Setup-$version.exe',
      url: Uri.parse('https://x/Tilawa-Setup-$version.exe'),
      sha256: 'e' * 64,
      size: 10,
    );
    return su.UpdateChoice(
      su.UpdateRelease(
        version: version,
        files: {'windows-x64': file},
        page: Uri.parse(
          'https://github.com/kiritexs/tilawa/releases/tag/v$version',
        ),
        notes: 'Notes',
      ),
      file,
    );
  }

  late _Updater updater;
  late _MemSettings settings;

  ProviderContainer make() => ProviderContainer.test(
    overrides: [
      settingsRepositoryProvider.overrideWithValue(settings),
      selfUpdaterProvider.overrideWithValue(updater),
    ],
  );

  setUp(() {
    updater = _Updater();
    settings = _MemSettings(const AppSettings());
  });

  test('a newer release is offered, and the check remembered', () async {
    final c = make();
    updater.offer = choice();
    await c.read(updateProvider.notifier).check();
    final u = c.read(updateProvider);
    expect(u.stage, UpdateStage.available);
    expect(u.notice, isTrue);
    expect(u.release!.version, '1.0.1');
    expect(u.release!.pageUrl, endsWith('/v1.0.1'));
    expect(c.read(settingsProvider).lastUpdateCheck, isPositive);
  });

  test('nothing newer is up to date, with no notice', () async {
    final c = make();
    await c.read(updateProvider.notifier).check();
    expect(c.read(updateProvider).stage, UpdateStage.upToDate);
    expect(c.read(updateProvider).notice, isFalse);
  });

  test('offline: the daily check stays silent, a manual one says so', () async {
    final c = make();
    updater.checkFailure = const su.UpdateFailure(
      su.UpdateStage.check,
      'could not be reached',
      host: 'api.github.com',
    );
    final updates = c.read(updateProvider.notifier);
    await updates.check();
    expect(c.read(updateProvider).stage, UpdateStage.idle);
    expect(c.read(updateProvider).problem, isNull);
    expect(
      c.read(settingsProvider).lastUpdateCheck,
      0,
      reason: 'not a check that happened: the next hourly tick tries again',
    );
    await updates.check(manual: true);
    expect(c.read(updateProvider).stage, UpdateStage.failed);
    expect(c.read(updateProvider).problem, UpdateProblem.offline);
  });

  test('a silent check that fails changes nothing shown', () async {
    final c = make();
    final updates = c.read(updateProvider.notifier);
    const offline = su.UpdateFailure(su.UpdateStage.check, 'unreachable');
    updater.checkFailure = offline;
    await updates.check(manual: true);
    await updates.check();
    expect(
      c.read(updateProvider).problem,
      UpdateProblem.offline,
      reason: 'the Check now message stays',
    );

    updater
      ..checkFailure = null
      ..offer = choice();
    await updates.check();
    updater.checkFailure = offline;
    await updates.check();
    expect(c.read(updateProvider).notice, isTrue, reason: 'the offer stays');
    expect(c.read(updateProvider).stage, UpdateStage.available);
  });

  test('rate limited or an error answer is not "offline"', () async {
    for (final failure in [
      su.UpdateFailure(
        su.UpdateStage.check,
        'rate limited',
        retryAt: DateTime(2026, 11, 30, 4),
      ),
      const su.UpdateFailure(
        su.UpdateStage.check,
        'GitHub answered 502',
        httpStatus: 502,
      ),
    ]) {
      final c = make();
      updater.checkFailure = failure;
      await c.read(updateProvider.notifier).check(manual: true);
      expect(c.read(updateProvider).problem, UpdateProblem.other);
    }
  });

  test('Later hides the notice until the next check', () async {
    final c = make();
    updater.offer = choice();
    final updates = c.read(updateProvider.notifier);
    await updates.check();
    updates.later();
    expect(c.read(updateProvider).notice, isFalse);
    await updates.check();
    expect(c.read(updateProvider).notice, isTrue);
  });

  test('Skip is remembered; only a manual check asks for it again', () async {
    final c = make();
    updater.offer = choice();
    final updates = c.read(updateProvider.notifier);
    await updates.check();
    updates.skip();
    expect(c.read(settingsProvider).skippedUpdate, '1.0.1');
    expect(c.read(updateProvider).notice, isFalse);
    await updates.check();
    expect(updater.skipped, '1.0.1', reason: 'the daily check skips it');
    await updates.check(manual: true);
    expect(updater.skipped, isNull, reason: 'asked for it');
  });

  test('Update hands the release over and shows the download', () async {
    final c = make();
    updater.offer = choice();
    final updates = c.read(updateProvider.notifier);
    await updates.check();
    final progress = <double?>[];
    c.listen(updateProvider, (_, u) => progress.add(u.progress));
    await updates.update();
    expect(updater.updated, ['1.0.1']);
    expect(updater.byHand, [false]);
    expect(progress, containsAll([0.5, 1.0]));
    expect(c.read(updateProvider).problem, isNull);
  });

  test('a release not signed by Tilawa installs nothing', () async {
    final c = make();
    updater
      ..offer = choice()
      ..failure = const su.UpdateFailure(su.UpdateStage.signature, 'x');
    final updates = c.read(updateProvider.notifier);
    await updates.check();
    await updates.update();
    expect(c.read(updateProvider).stage, UpdateStage.failed);
    expect(c.read(updateProvider).problem, UpdateProblem.unverified);
  });

  test('a file of another size or hash is reported the same way', () async {
    for (final stage in [su.UpdateStage.size, su.UpdateStage.sha256]) {
      final c = make();
      updater
        ..offer = choice()
        ..failure = su.UpdateFailure(stage, 'x');
      final updates = c.read(updateProvider.notifier);
      await updates.check();
      await updates.update();
      expect(c.read(updateProvider).problem, UpdateProblem.unverified);
    }
  });

  test(
    'a download that never arrives says so; quitting says nothing',
    () async {
      final c = make();
      updater
        ..offer = choice()
        ..failure = const su.UpdateFailure(su.UpdateStage.download, 'x');
      final updates = c.read(updateProvider.notifier);
      await updates.check();
      await updates.update();
      expect(c.read(updateProvider).problem, UpdateProblem.offline);

      updater.failure = const su.UpdateFailure(su.UpdateStage.cancelled, 'x');
      await updates.update();
      expect(c.read(updateProvider).stage, UpdateStage.available);
      expect(c.read(updateProvider).problem, isNull);
    },
  );

  test('an update that didn\'t land is said, then handed over', () async {
    final c = make();
    updater
      ..offer = choice()
      ..start = _failedStart('1.0.1', attempts: 1);
    final updates = c.read(updateProvider.notifier);
    await updates.confirmStart();
    await updates.check();
    expect(c.read(updateProvider).problem, UpdateProblem.notInstalled);
    await updates.update();
    expect(updater.byHand, [false], reason: 'one more try');

    final again = make();
    updater.start = _failedStart('1.0.1', attempts: 2);
    final updates2 = again.read(updateProvider.notifier);
    await updates2.confirmStart();
    await updates2.check();
    await updates2.update();
    expect(updater.byHand.last, isTrue, reason: 'the file, to the person');
  });

  test(
    'a release no key verifies: said after Check now, never offered',
    () async {
      final c = make();
      updater.unverified = '1.0.1';
      final updates = c.read(updateProvider.notifier);
      await updates.check();
      expect(c.read(updateProvider).stage, UpdateStage.idle);
      expect(c.read(updateProvider).notice, isFalse);
      expect(c.read(settingsProvider).lastUpdateCheck, isPositive);
      await updates.check(manual: true);
      final u = c.read(updateProvider);
      expect(u.stage, UpdateStage.failed);
      expect(u.problem, UpdateProblem.cantVerify);
      expect(u.release, isNull);
      expect(u.notice, isFalse);
    },
  );

  test('the releases page link opens Tilawa\'s list of releases', () async {
    final c = make();
    await c.read(updateProvider.notifier).openReleasesPage();
    expect(updater.opened, ['https://github.com/kiritexs/tilawa/releases']);
  });

  test('What\'s new opens the release page', () async {
    final c = make();
    updater.offer = choice();
    final updates = c.read(updateProvider.notifier);
    await updates.check();
    await updates.openReleasePage();
    expect(updater.opened, [endsWith('/releases/tag/v1.0.1')]);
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

    updater.offer = choice();
    await tester.runAsync(() => c.read(updateProvider.notifier).check());
    await tester.pumpAndSettle();
    expect(find.text('Tilawa 1.0.1 is available'), findsOneWidget);
    expect(find.text('Update'), findsOneWidget);

    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();
    expect(find.text('Tilawa 1.0.1 is available'), findsNothing);
  });
}

/// A [su.StartFailed] for [version], tried [attempts] times.
su.StartFailed _failedStart(String version, {required int attempts}) =>
    su.StartFailed(
      su.PendingInstall(
        version: version,
        target: 'windows-x64',
        attempts: attempts,
        at: DateTime(2026, 11, 30),
      ),
    );

/// Finds [offer], records what it was asked, installs nothing.
class _Updater extends SelfUpdater {
  _Updater() : super(quit: () async {});

  su.UpdateChoice? offer;
  su.StartCheck start = const su.StartNothing();
  su.UpdateFailure? failure;
  su.UpdateFailure? checkFailure;
  String? unverified;
  String? skipped;
  final updated = <String>[];
  final byHand = <bool>[];
  final opened = <String>[];

  @override
  Future<String> appVersion() async => '1.0.0';

  @override
  String? get unverifiedVersion => unverified;

  @override
  Future<su.StartCheck?> confirmStart() async => start;

  @override
  Future<su.UpdateChoice?> check({String? skipped}) async {
    this.skipped = skipped;
    if (checkFailure case final f?) throw f;
    return offer;
  }

  @override
  Future<su.InstallStart> update(
    su.UpdateChoice choice, {
    bool byHand = false,
    void Function(int got, int total)? onProgress,
  }) async {
    this.byHand.add(byHand);
    if (failure case final f?) throw f;
    onProgress?.call(5, 10);
    onProgress?.call(10, 10);
    updated.add(choice.release.version);
    return su.InstallStart.quitting;
  }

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
