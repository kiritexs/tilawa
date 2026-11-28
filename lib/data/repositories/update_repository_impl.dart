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
  Future<List<AppRelease>> releases() async {
    final List<ReleaseDto> dtos;
    try {
      dtos = await _remote.releases();
    } on ServerFailure catch (e) {
      // The repository isn't there (or isn't public).
      if (e.status == 404) return const [];
      rethrow;
    }
    return [
      for (final d in dtos)
        if (!d.draft && !d.prerelease && d.tag.isNotEmpty) _toEntity(d),
    ];
  }

  static AppRelease _toEntity(ReleaseDto dto) => AppRelease(
    version: dto.tag.replaceFirst(RegExp('^[vV]'), ''),
    pageUrl: dto.pageUrl,
    notes: dto.notes,
    assets: [
      for (final a in dto.assets)
        if (a.name.isNotEmpty && a.url.isNotEmpty)
          ReleaseAsset(name: a.name, url: a.url, size: a.size),
    ],
  );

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
