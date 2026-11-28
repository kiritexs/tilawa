import 'package:tilawa/core/network/api_client.dart';
import 'package:tilawa/data/models/release_dtos.dart';

/// Tilawa's releases on GitHub (api.github.com, no sign-in: 60 requests an
/// hour per address, far above one check a day). Without sign-in, drafts
/// are never listed.
class GithubReleasesDataSource {
  GithubReleasesDataSource(this._api, {this.repo = 'kiritexs/tilawa'});

  final ApiClient _api;

  /// "owner/name".
  final String repo;

  /// The most recent releases, newest first. Several, not only the latest:
  /// a release may carry installers for some systems only.
  Future<List<ReleaseDto>> releases() async => [
    for (final j in await _api.getJsonList('/repos/$repo/releases', {
      'per_page': '30',
    }))
      if (j is Map<String, dynamic>) ReleaseDto.fromJson(j),
  ];

  Stream<List<int>> download(String url, {void Function(int total)? onTotal}) =>
      _api.download(url, onTotal: onTotal);
}
