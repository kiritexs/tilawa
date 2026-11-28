/// A published Tilawa release on GitHub (drafts and pre-releases aren't
/// offered).
class AppRelease {
  const AppRelease({
    required this.version,
    required this.pageUrl,
    required this.notes,
    required this.assets,
  });

  /// Without the tag's leading "v": "1.0.1".
  final String version;

  /// The release's page, for its notes and the downloads.
  final String pageUrl;

  /// The release notes as written on GitHub (Markdown).
  final String notes;

  final List<ReleaseAsset> assets;
}

/// One file attached to a release.
class ReleaseAsset {
  const ReleaseAsset({
    required this.name,
    required this.url,
    required this.size,
  });

  final String name;

  /// Where the file downloads from.
  final String url;

  /// In bytes.
  final int size;
}

/// The systems Tilawa ships an installer for.
enum UpdatePlatform { windows, macos, linux }
