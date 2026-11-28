import 'package:tilawa/core/network/api_client.dart';
import 'package:tilawa/data/models/release_dtos.dart';

/// Tilawa's releases on GitHub (api.github.com, no sign-in: 60 requests an
/// hour per address, far above one check a day). "Latest" never returns a
/// draft or a pre-release.
class GithubReleasesDataSource {
  GithubReleasesDataSource(this._api, {this.repo = 'kiritexs/tilawa'});

  final ApiClient _api;

  /// "owner/name".
  final String repo;

  Future<ReleaseDto> latest() async =>
      ReleaseDto.fromJson(await _api.getJson('/repos/$repo/releases/latest'));

  Stream<List<int>> download(String url, {void Function(int total)? onTotal}) =>
      _api.download(url, onTotal: onTotal);
}
