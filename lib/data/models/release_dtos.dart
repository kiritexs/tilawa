/// Wire shape of GitHub's "latest release" response, the fields the
/// updater reads.
library;

class ReleaseDto {
  ReleaseDto.fromJson(Map<String, dynamic> j)
    : tag = j['tag_name'] as String? ?? '',
      pageUrl = j['html_url'] as String? ?? '',
      notes = j['body'] as String? ?? '',
      draft = j['draft'] as bool? ?? false,
      prerelease = j['prerelease'] as bool? ?? false,
      assets = [
        for (final a in (j['assets'] as List?) ?? const [])
          if (a is Map<String, dynamic>) ReleaseAssetDto.fromJson(a),
      ];

  final String tag;
  final String pageUrl;
  final String notes;
  final bool draft;
  final bool prerelease;
  final List<ReleaseAssetDto> assets;
}

class ReleaseAssetDto {
  ReleaseAssetDto.fromJson(Map<String, dynamic> j)
    : name = j['name'] as String? ?? '',
      url = j['browser_download_url'] as String? ?? '',
      size = j['size'] as int? ?? 0;

  final String name;
  final String url;
  final int size;
}
