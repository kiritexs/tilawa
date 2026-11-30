/// A newer Tilawa release on offer: what the notice, the tray item and
/// Settings show.
class AppRelease {
  const AppRelease({
    required this.version,
    required this.pageUrl,
    this.notes = '',
  });

  /// Without the tag's leading "v": "1.0.1".
  final String version;

  /// The release's page, for its notes and the downloads; empty if unknown.
  final String pageUrl;

  /// The release notes as written on GitHub (Markdown).
  final String notes;
}
