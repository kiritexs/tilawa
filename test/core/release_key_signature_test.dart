import 'dart:io';

import 'package:app_self_update/app_self_update.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tilawa/core/platform/release_keys.dart';

/// The keys in release_keys.dart are the owner's: test/fixtures/release_keys
/// holds a file signed once with the main key and once with the backup
/// (`sign`, on the owner's computer). A key typed wrong, swapped or lost
/// fails here before a release ships, instead of every copy passing over
/// every update.
void main() {
  const dir = 'test/fixtures/release_keys';
  final bytes = File('$dir/key-check.txt').readAsBytesSync();

  Future<bool> verifies(String manifest, String key) async {
    final parsed = ReleaseManifest.parse(
      File('$dir/$manifest').readAsStringSync(),
    );
    final entry = parsed!.files['windows-x64']!;
    expect(entry.size, bytes.length);
    final file = UpdateFile(
      target: 'windows-x64',
      name: entry.name,
      url: Uri.parse('https://example.invalid/${entry.name}'),
      sha256: entry.sha256,
      size: entry.size,
      signature: entry.signature,
    );
    return Ed25519Verifier.forApp('tilawa', publicKeys: [key]).verify(
      UpdateRelease(version: '1.1.0', files: {'windows-x64': file}),
      file,
    );
  }

  final [mainKey, backupKey] = releasePublicKeys;

  test(
    'the main key in the build verifies the main key\'s signature',
    () async {
      expect(await verifies('release-main.json', mainKey), isTrue);
      expect(await verifies('release-main.json', backupKey), isFalse);
    },
  );

  test('the backup key verifies the backup\'s signature', () async {
    expect(await verifies('release-backup.json', backupKey), isTrue);
    expect(await verifies('release-backup.json', mainKey), isFalse);
  });
}
