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

  test("lists published releases, without the tag's v", () async {
    late Uri asked;
    final r = await repo((req) {
      asked = req.url;
      return http.Response(jsonEncode([release()]), 200);
    }).releases();
    expect(asked.path, '/repos/kiritexs/tilawa/releases');
    expect(asked.queryParameters['per_page'], '30');
    expect(r.single.version, '1.0.1');
    expect(r.single.notes, 'Notes');
    expect(r.single.assets.map((a) => a.name), ['Tilawa-Setup-1.0.1.exe']);
    expect(r.single.assets.single.size, 1234);
  });

  test('a missing repository (404) lists nothing', () async {
    expect(await repo((_) => http.Response('{}', 404)).releases(), isEmpty);
  });

  test('drafts and pre-releases are left out', () async {
    final r = await repo(
      (_) => http.Response(
        jsonEncode([release(draft: true), release(pre: true), release()]),
        200,
      ),
    ).releases();
    expect(r, hasLength(1));
  });

  test('other failures still reach the caller', () async {
    await expectLater(
      repo((_) => http.Response('', 500)).releases(),
      throwsA(isA<ServerFailure>()),
    );
  });
}
