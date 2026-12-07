import 'package:app_self_update/app_self_update.dart' as su;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tilawa/domain/entities/app_release.dart';
import 'package:tilawa/presentation/providers/app_providers.dart';
import 'package:tilawa/presentation/settings/providers/settings_controller.dart';

enum UpdateStage { idle, checking, upToDate, available, downloading, failed }

/// Why the last check or update didn't work, for the message.
enum UpdateProblem { offline, unverified, cantVerify, notInstalled, other }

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

/// The running app's version ("1.0.0"), for Settings.
final appVersionProvider = FutureProvider<String>(
  (ref) => ref.read(selfUpdaterProvider).appVersion(),
);

class UpdateController extends Notifier<UpdateState> {
  /// The release and file on offer, as the package picked them.
  su.UpdateChoice? _choice;

  /// An update that was started but didn't land (SmartScreen, say), and
  /// how many times: after two, Update hands the file over instead.
  String? _failedVersion;
  int _failedAttempts = 0;

  @override
  UpdateState build() => const UpdateState();

  /// Once, early at start: did the last update land? One that didn't is
  /// said on its notice at the next check.
  Future<void> confirmStart() async {
    try {
      final check = await ref.read(selfUpdaterProvider).confirmStart();
      if (check is su.StartFailed) {
        _failedVersion = check.pending.version;
        _failedAttempts = check.pending.attempts;
      }
    } on Object {
      // Nothing to report: the next update simply starts afresh.
    }
  }

  /// Looks for a newer release. [manual] (Settings → Check now) also
  /// offers a version the user skipped, and reports failures; the daily
  /// check on its own stays silent.
  Future<void> check({bool manual = false}) async {
    if (state.stage == UpdateStage.checking ||
        state.stage == UpdateStage.downloading) {
      return;
    }
    final updater = ref.read(selfUpdaterProvider);
    final before = state;
    state = UpdateState(stage: UpdateStage.checking, current: state.current);
    try {
      final current = state.current.isNotEmpty
          ? state.current
          : await updater.appVersion();
      final skipped = manual ? null : ref.read(settingsProvider).skippedUpdate;
      final choice = await updater.check(
        skipped: (skipped?.isEmpty ?? true) ? null : skipped,
      );
      if (!ref.mounted) return;
      ref
          .read(settingsProvider.notifier)
          .update(
            (s) => s.copyWith(
              lastUpdateCheck: DateTime.now().millisecondsSinceEpoch,
            ),
          );
      // A newer release no trusted key verifies: said after Check now
      // only, never as a notice, and never offered or linked to.
      if (choice == null && updater.unverifiedVersion != null) {
        _choice = null;
        state = manual
            ? UpdateState(
                stage: UpdateStage.failed,
                current: current,
                problem: UpdateProblem.cantVerify,
              )
            : before;
        return;
      }
      _choice = choice;
      final release = choice == null
          ? null
          : AppRelease(
              version: choice.release.version,
              pageUrl: choice.release.page?.toString() ?? '',
              notes: choice.release.notes ?? '',
            );
      state = UpdateState(
        stage: release != null ? UpdateStage.available : UpdateStage.upToDate,
        current: current,
        release: release,
        problem: release != null && release.version == _failedVersion
            ? UpdateProblem.notInstalled
            : null,
      );
    } on Object catch (e) {
      if (!ref.mounted) return;
      // The daily check fails silently: whatever showed before (an offer,
      // the message of a Check now) stays as it was.
      state = manual
          ? UpdateState(
              stage: UpdateStage.failed,
              current: state.current,
              problem: _problemOf(e),
            )
          : before;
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
    _choice = null;
    state = UpdateState(current: state.current);
  }

  /// Opens Tilawa's list of releases, whatever the last check found.
  Future<void> openReleasesPage() =>
      ref.read(selfUpdaterProvider).openReleasesPage();

  /// Opens the release's page (its notes and every download).
  Future<void> openReleasePage() async {
    final url = state.release?.pageUrl ?? '';
    if (url.isNotEmpty) await ref.read(selfUpdaterProvider).openPage(url);
  }

  /// The user chose to update; see [SelfUpdater.update] for what each
  /// system does. On Windows Tilawa quits here and its setup reopens it.
  Future<void> update() async {
    final choice = _choice;
    if (choice == null || state.stage == UpdateStage.downloading) return;
    state = state.copyWith(
      stage: UpdateStage.downloading,
      progress: 0,
      clearProblem: true,
    );
    var shown = 0.0;
    try {
      await ref
          .read(selfUpdaterProvider)
          .update(
            choice,
            byHand:
                choice.release.version == _failedVersion &&
                _failedAttempts >= 2,
            onProgress: (got, total) {
              if (!ref.mounted || total <= 0) return;
              final p = (got / total).clamp(0.0, 1.0);
              // Whole percents: a 30 MB file arrives in hundreds of chunks.
              if (p - shown >= 0.01 || p == 1) {
                shown = p;
                state = state.copyWith(progress: p);
              }
            },
          );
      if (!ref.mounted) return;
      state = state.copyWith(stage: UpdateStage.available);
    } on su.UpdateFailure catch (e) {
      if (!ref.mounted) return;
      state = e.stage == su.UpdateStage.cancelled
          ? state.copyWith(stage: UpdateStage.available)
          : state.copyWith(stage: UpdateStage.failed, problem: _problemOf(e));
    } on Object catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(stage: UpdateStage.failed, problem: _problemOf(e));
    }
  }

  static UpdateProblem _problemOf(Object e) => switch (e) {
    // No answer from GitHub (offline, a timeout, a page that isn't
    // GitHub's). A rate limit or an error answer reached GitHub: the
    // general message.
    su.UpdateFailure(
      stage: su.UpdateStage.check,
      httpStatus: null,
      retryAt: null,
    ) =>
      UpdateProblem.offline,
    su.UpdateFailure(
      stage: su.UpdateStage.signature ||
          su.UpdateStage.size ||
          su.UpdateStage.sha256,
    ) =>
      UpdateProblem.unverified,
    su.UpdateFailure(stage: su.UpdateStage.download) => UpdateProblem.offline,
    _ => UpdateProblem.other,
  };
}
