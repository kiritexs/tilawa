import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tilawa/core/errors/failure.dart';
import 'package:tilawa/core/network/api_client.dart';
import 'package:tilawa/data/datasources/remote/github_releases_data_source.dart';
import 'package:tilawa/data/repositories/update_repository_impl.dart';

/// GitHub's "latest release" answer, mapped to what the updater offers.
void main() {
  UpdateRepositoryImpl repo(http.Response Function(http.Request) answer) =>
      UpdateRepositoryImpl(
        GithubReleasesDataSource(
          ApiClient(
            baseUrl: 'https://api.github.com',
            client: MockClient((req) async => answer(req)),
          ),
        ),
      );

  Map<String, dynamic> release({bool draft = false, bool pre = false}) => {
    'tag_name': 'v1.0.1',
    'html_url': 'https://github.com/kiritexs/tilawa/releases/tag/v1.0.1',
    'body': 'Notes',
    'draft': draft,
    'prerelease': pre,
    'assets': [
      {
        'name': 'Tilawa-Setup-1.0.1.exe',
        'browser_download_url': 'https://github.com/x/Tilawa-Setup-1.0.1.exe',
        'size': 1234,
      },
      {'name': '', 'browser_download_url': 'https://x', 'size': 1},
    ],
  };

  test('maps the latest release, without the tag\'s v', () async {
    late Uri asked;
    final r = await repo((req) {
      asked = req.url;
      return http.Response(jsonEncode(release()), 200);
    }).latest();
    expect(asked.path, '/repos/kiritexs/tilawa/releases/latest');
    expect(r!.version, '1.0.1');
    expect(r.notes, 'Notes');
    expect(r.assets.map((a) => a.name), ['Tilawa-Setup-1.0.1.exe']);
    expect(r.assets.single.size, 1234);
  });

  test('no published release (404) is nothing to offer', () async {
    expect(await repo((_) => http.Response('{}', 404)).latest(), isNull);
  });

  test('drafts and pre-releases are never offered', () async {
    for (final j in [release(draft: true), release(pre: true)]) {
      expect(
        await repo((_) => http.Response(jsonEncode(j), 200)).latest(),
        isNull,
      );
    }
  });

  test('other failures still reach the caller', () async {
    await expectLater(
      repo((_) => http.Response('', 500)).latest(),
      throwsA(isA<ServerFailure>()),
    );
  });
}
