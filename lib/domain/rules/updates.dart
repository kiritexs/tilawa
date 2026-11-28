/// How the updater decides: which version is newer, which file to fetch,
/// what its checksum must be, and when to look again. Pure and tested.
library;

import 'package:tilawa/domain/entities/app_release.dart';

/// The file every release carries with each installer's SHA-256
/// (`sha256sum` format: `<hex>  <file name>` per line).
const checksumsAsset = 'SHA256SUMS.txt';

/// How often Tilawa looks for a release on its own.
const updateCheckEvery = Duration(hours: 24);

/// Compares dotted versions ("1.0.10" > "1.0.9"), ignoring a leading "v",
/// a build number ("+2") and a pre-release tail ("-beta"). Negative when
/// [a] is older than [b], zero when equal, positive when newer.
int compareVersions(String a, String b) {
  List<int> parts(String v) => v
      .trim()
      .replaceFirst(RegExp('^[vV]'), '')
      .split(RegExp('[+-]'))
      .first
      .split('.')
      .map((p) => int.tryParse(p) ?? 0)
      .toList();
  final x = parts(a), y = parts(b);
  for (var i = 0; i < x.length || i < y.length; i++) {
    final d = (i < x.length ? x[i] : 0) - (i < y.length ? y[i] : 0);
    if (d != 0) return d;
  }
  return 0;
}

/// Whether [release] is worth offering on [platform]: it carries this
/// system's installer (a release made for other systems only is never
/// offered), is newer than [current], and isn't the version the user
/// chose to skip.
bool offerUpdate(
  AppRelease release, {
  required String current,
  required UpdatePlatform platform,
  String? skipped,
}) =>
    installerFor(release, platform) != null &&
    compareVersions(release.version, current) > 0 &&
    (skipped == null || compareVersions(release.version, skipped) != 0);

/// The release to offer on [platform] among [releases]: the newest one
/// that carries this system's installer, if [offerUpdate] says so. Not
/// simply the latest release: after a Windows-only 1.0.1 and a Linux-only
/// 1.0.2, Windows is still offered 1.0.1.
AppRelease? releaseToOffer(
  Iterable<AppRelease> releases, {
  required String current,
  required UpdatePlatform platform,
  String? skipped,
}) {
  AppRelease? newest;
  for (final r in releases) {
    if (installerFor(r, platform) == null) continue;
    if (newest == null || compareVersions(r.version, newest.version) > 0) {
      newest = r;
    }
  }
  return newest != null &&
          offerUpdate(
            newest,
            current: current,
            platform: platform,
            skipped: skipped,
          )
      ? newest
      : null;
}

/// The installer for [platform] among [release]'s files, as the release
/// workflow names them: `Tilawa-Setup-<v>.exe`, `Tilawa-<v>.dmg`,
/// `tilawa-<v>-linux-x64.tar.gz`. Null when the release has none.
ReleaseAsset? installerFor(AppRelease release, UpdatePlatform platform) {
  bool fits(String n) => switch (platform) {
    UpdatePlatform.windows => n.endsWith('.exe'),
    UpdatePlatform.macos => n.endsWith('.dmg'),
    UpdatePlatform.linux => n.contains('linux-x64') && n.endsWith('.tar.gz'),
  };
  for (final a in release.assets) {
    if (fits(a.name.toLowerCase())) return a;
  }
  return null;
}

/// [fileName]'s SHA-256 (lower-case hex) in a `sha256sum` listing, or null
/// when it isn't listed. Binary-mode names ("*file") count too.
String? checksumFor(String listing, String fileName) {
  for (final line in listing.split('\n')) {
    final m = RegExp(r'^([0-9a-fA-F]{64})\s+\*?(.+?)\s*$').firstMatch(line);
    if (m != null && m.group(2) == fileName) return m.group(1)!.toLowerCase();
  }
  return null;
}

/// Whether an automatic check is due: never checked, or [updateCheckEvery]
/// has passed since [lastCheckMs] (milliseconds since the epoch).
bool updateCheckDue(DateTime now, int lastCheckMs) =>
    lastCheckMs <= 0 ||
    now.difference(DateTime.fromMillisecondsSinceEpoch(lastCheckMs)) >=
        updateCheckEvery;
