import 'package:flutter_test/flutter_test.dart';
import 'package:tilawa/domain/entities/app_release.dart';
import 'package:tilawa/domain/rules/updates.dart';

AppRelease _release(String version, [List<String> files = const []]) =>
    AppRelease(
      version: version,
      pageUrl: 'https://github.com/kiritexs/tilawa/releases/tag/v$version',
      notes: '',
      assets: [
        for (final f in files)
          ReleaseAsset(name: f, url: 'https://example.test/$f', size: 10),
      ],
    );

void main() {
  group('compareVersions', () {
    test('compares each number, not the text', () {
      expect(compareVersions('1.0.10', '1.0.9'), isPositive);
      expect(compareVersions('1.2.0', '1.10.0'), isNegative);
      expect(compareVersions('2.0.0', '1.99.99'), isPositive);
    });
    test('ignores a leading v, a build number and a pre-release tail', () {
      expect(compareVersions('v1.0.1', '1.0.1'), 0);
      expect(compareVersions('1.0.1+7', '1.0.1+2'), 0);
      expect(compareVersions('1.0.1-beta', '1.0.1'), 0);
    });
    test('missing parts count as zero', () {
      expect(compareVersions('1.1', '1.1.0'), 0);
      expect(compareVersions('1.1.1', '1.1'), isPositive);
    });
  });

  group('offerUpdate', () {
    test('only a newer version', () {
      expect(offerUpdate(_release('1.0.1'), current: '1.0.0'), isTrue);
      expect(offerUpdate(_release('1.0.0'), current: '1.0.0'), isFalse);
      expect(offerUpdate(_release('0.9.0'), current: '1.0.0'), isFalse);
    });
    test('not the skipped version, but a newer one again', () {
      expect(
        offerUpdate(_release('1.0.1'), current: '1.0.0', skipped: '1.0.1'),
        isFalse,
      );
      expect(
        offerUpdate(_release('1.0.2'), current: '1.0.0', skipped: '1.0.1'),
        isTrue,
      );
    });
  });

  test('installerFor picks each system\'s file', () {
    final r = _release('1.0.1', [
      'SHA256SUMS.txt',
      'Tilawa-1.0.1.dmg',
      'Tilawa-Setup-1.0.1.exe',
      'tilawa-1.0.1-linux-x64.tar.gz',
    ]);
    expect(
      installerFor(r, UpdatePlatform.windows)!.name,
      'Tilawa-Setup-1.0.1.exe',
    );
    expect(installerFor(r, UpdatePlatform.macos)!.name, 'Tilawa-1.0.1.dmg');
    expect(
      installerFor(r, UpdatePlatform.linux)!.name,
      'tilawa-1.0.1-linux-x64.tar.gz',
    );
    expect(installerFor(_release('1.0.1'), UpdatePlatform.windows), isNull);
  });

  group('checksumFor', () {
    final a = 'a' * 64, b = 'B' * 64;
    final listing =
        '$a  Tilawa-Setup-1.0.1.exe\n'
        '$b *Tilawa-1.0.1.dmg\n';
    test('reads sha256sum lines, text and binary mode', () {
      expect(checksumFor(listing, 'Tilawa-Setup-1.0.1.exe'), a);
      expect(checksumFor(listing, 'Tilawa-1.0.1.dmg'), b.toLowerCase());
    });
    test('null for a file that isn\'t listed or a broken line', () {
      expect(checksumFor(listing, 'other.exe'), isNull);
      expect(checksumFor('abc  Tilawa-Setup-1.0.1.exe', 'x'), isNull);
    });
  });

  test('a check is due when never made or a day has passed', () {
    final now = DateTime(2026, 11, 28, 12);
    int ago(Duration d) => now.subtract(d).millisecondsSinceEpoch;
    expect(updateCheckDue(now, 0), isTrue);
    expect(updateCheckDue(now, ago(const Duration(hours: 23))), isFalse);
    expect(updateCheckDue(now, ago(const Duration(hours: 24))), isTrue);
  });
}
