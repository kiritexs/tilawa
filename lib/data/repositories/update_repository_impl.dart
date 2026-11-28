import 'dart:convert';

import 'package:tilawa/core/errors/failure.dart';
import 'package:tilawa/data/datasources/remote/github_releases_data_source.dart';
import 'package:tilawa/data/models/release_dtos.dart';
import 'package:tilawa/domain/entities/app_release.dart';
import 'package:tilawa/domain/repositories/repositories.dart';

class UpdateRepositoryImpl implements UpdateRepository {
  UpdateRepositoryImpl(this._remote);

  final GithubReleasesDataSource _remote;

  @override
  Future<AppRelease?> latest() async {
    final ReleaseDto dto;
    try {
      dto = await _remote.latest();
    } on ServerFailure catch (e) {
      // No published release yet (or the repository isn't public).
      if (e.status == 404) return null;
      rethrow;
    }
    if (dto.draft || dto.prerelease || dto.tag.isEmpty) return null;
    return AppRelease(
      version: dto.tag.replaceFirst(RegExp('^[vV]'), ''),
      pageUrl: dto.pageUrl,
      notes: dto.notes,
      assets: [
        for (final a in dto.assets)
          if (a.name.isNotEmpty && a.url.isNotEmpty)
            ReleaseAsset(name: a.name, url: a.url, size: a.size),
      ],
    );
  }

  @override
  Future<String> text(String url) async {
    final bytes = <int>[];
    await for (final chunk in _remote.download(url)) {
      bytes.addAll(chunk);
    }
    return utf8.decode(bytes, allowMalformed: true);
  }

  @override
  Stream<List<int>> download(String url, {void Function(int total)? onTotal}) =>
      _remote.download(url, onTotal: onTotal);
}
