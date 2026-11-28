import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tilawa/core/errors/failure.dart';
import 'package:tilawa/core/platform/update_installer.dart';
import 'package:tilawa/domain/entities/app_release.dart';
import 'package:tilawa/domain/rules/updates.dart';
import 'package:tilawa/presentation/providers/app_providers.dart';
import 'package:tilawa/presentation/settings/providers/settings_controller.dart';

enum UpdateStage { idle, checking, upToDate, available, downloading, failed }

/// Why the last check or download didn't work, for the message.
enum UpdateProblem { offline, unverified, other }

/// What the updater knows. Nothing here ever installs by itself: the user
/// picks Update, Later or Skip.
class UpdateState {
  const UpdateState({
    this.stage = UpdateStage.idle,
    this.current = '',
    this.release,
    this.progress,
    this.problem,
    this.dismissed = false,
  });

  final UpdateStage stage;

  /// The running app's version, once known.
  final String current;

  /// The release on offer, newer than [current] and not skipped.
  final AppRelease? release;

  /// 0..1 while downloading; null when the size isn't known.
  final double? progress;
  final UpdateProblem? problem;

  /// "Later" was chosen: the notice hides until the next check.
  final bool dismissed;

  /// Whether the banner, the tray item and the Settings dot show.
  bool get notice => release != null && !dismissed;

  UpdateState copyWith({
    UpdateStage? stage,
    double? progress,
    UpdateProblem? problem,
    bool clearProblem = false,
    bool? dismissed,
  }) => UpdateState(
    stage: stage ?? this.stage,
    current: current,
    release: release,
    progress: progress ?? this.progress,
    problem: clearProblem ? null : (problem ?? this.problem),
    dismissed: dismissed ?? this.dismissed,
  );
}

final updateProvider = NotifierProvider<UpdateController, UpdateState>(
  UpdateController.new,
);

/// The system this build runs on (a seam for tests).
final updatePlatformProvider = Provider<UpdatePlatform>(
  (ref) => Platform.isWindows
      ? UpdatePlatform.windows
      : Platform.isMacOS
      ? UpdatePlatform.macos
      : UpdatePlatform.linux,
);

/// The running app's version ("1.0.0"), for Settings.
final appVersionProvider = FutureProvider<String>(
  (ref) => ref.read(updateInstallerProvider).appVersion(),
);

class UpdateController extends Notifier<UpdateState> {
  @override
  UpdateState build() => const UpdateState();

  /// Looks for a newer release. [manual] (Settings → Check now) also
  /// offers a version the user skipped, and reports failures; the daily
  /// check on its own stays silent when it can't reach GitHub.
  Future<void> check({bool manual = false}) async {
    if (state.stage == UpdateStage.checking ||
        state.stage == UpdateStage.downloading) {
      return;
    }
    final installer = ref.read(updateInstallerProvider);
    final repo = ref.read(updateRepositoryProvider);
    state = UpdateState(stage: UpdateStage.checking, current: state.current);
    try {
      final current = state.current.isNotEmpty
          ? state.current
          : await installer.appVersion();
      final releases = await repo.releases();
      if (!ref.mounted) return;
      ref
          .read(settingsProvider.notifier)
          .update(
            (s) => s.copyWith(
              lastUpdateCheck: DateTime.now().millisecondsSinceEpoch,
            ),
          );
      final skipped = manual ? null : ref.read(settingsProvider).skippedUpdate;
      final release = releaseToOffer(
        releases,
        current: current,
        platform: ref.read(updatePlatformProvider),
        skipped: (skipped?.isEmpty ?? true) ? null : skipped,
      );
      state = UpdateState(
        stage: release != null ? UpdateStage.available : UpdateStage.upToDate,
        current: current,
        release: release,
      );
    } on Object catch (e) {
      if (!ref.mounted) return;
      state = UpdateState(
        stage: manual ? UpdateStage.failed : UpdateStage.idle,
        current: state.current,
        problem: manual ? _problemOf(e) : null,
      );
    }
  }

  /// Hides the notice until the next check.
  void later() => state = state.copyWith(dismissed: true);

  /// Never offers this version again; a newer one is still offered.
  void skip() {
    final release = state.release;
    if (release == null) return;
    ref
        .read(settingsProvider.notifier)
        .update((s) => s.copyWith(skippedUpdate: release.version));
    state = UpdateState(current: state.current);
  }

  /// Opens the release's page (its notes and every download).
  Future<void> openReleasePage() async {
    final release = state.release;
    if (release != null) {
      await ref.read(updateInstallerProvider).openPage(release.pageUrl);
    }
  }

  /// The user chose to update. Windows: download, check the SHA-256 the
  /// release lists, run the installer (it closes Tilawa and upgrades it).
  /// macOS: the same, then the .dmg opens. Linux, or a release without
  /// this system's installer: the release page opens.
  Future<void> update() async {
    final release = state.release;
    if (release == null || state.stage == UpdateStage.downloading) return;
    final installer = ref.read(updateInstallerProvider);
    final platform = ref.read(updatePlatformProvider);
    final asset = installerFor(release, platform);
    if (platform == UpdatePlatform.linux || asset == null) {
      await installer.openPage(release.pageUrl);
      return;
    }
    final repo = ref.read(updateRepositoryProvider);
    state = state.copyWith(
      stage: UpdateStage.downloading,
      progress: 0,
      clearProblem: true,
    );
    try {
      final sums = release.assets
          .where((a) => a.name == checksumsAsset)
          .firstOrNull;
      final expected = sums == null
          ? null
          : checksumFor(await repo.text(sums.url), asset.name);
      if (expected == null) throw ChecksumMismatch(asset.name);
      var shown = 0.0;
      final file = await installer.save(
        repo.download(asset.url),
        asset.name,
        expectedSha256: expected,
        onReceived: (received) {
          if (!ref.mounted || asset.size <= 0) return;
          final p = (received / asset.size).clamp(0.0, 1.0);
          // Whole percents: a 30 MB file arrives in hundreds of chunks.
          if (p - shown >= 0.01 || p == 1) {
            shown = p;
            state = state.copyWith(progress: p);
          }
        },
      );
      if (!ref.mounted) return;
      await installer.run(file);
      if (!ref.mounted) return;
      state = state.copyWith(stage: UpdateStage.available);
    } on Object catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(stage: UpdateStage.failed, problem: _problemOf(e));
    }
  }

  static UpdateProblem _problemOf(Object e) => switch (e) {
    ChecksumMismatch() => UpdateProblem.unverified,
    UnreachableFailure() => UpdateProblem.offline,
    _ => UpdateProblem.other,
  };
}
