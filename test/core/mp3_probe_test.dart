import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tilawa/core/network/mp3_probe.dart';

/// Which recordings the player may jump about in by calculation. A wrong
/// yes would put the voice seconds away from the text.
void main() {
  // MPEG 1, 44.1 kHz. At 128 kbps a frame is 417.96 bytes: 417 or, padded,
  // 418, whichever keeps to that.
  const rates = {64: 0x50, 128: 0x90, 192: 0xB0};
  List<int> frame(int kbps, {String note = '', bool padded = false}) {
    final f = Uint8List(144000 * kbps ~/ 44100 + (padded ? 1 : 0));
    f.setAll(0, [0xFF, 0xFB, rates[kbps]! | (padded ? 2 : 0), 0xC0]);
    f.setAll(36, note.codeUnits);
    return f;
  }

  List<int> frames(int n, {int kbps = 128, bool pads = true}) {
    int until(int i) => 144000 * kbps * i ~/ 44100;
    return [
      for (var i = 0; i < n; i++)
        ...frame(
          kbps,
          padded: pads && until(i + 1) - until(i) > 144000 * kbps ~/ 44100,
        ),
    ];
  }

  var asked = 0;
  Mp3Probe serving(List<int> file, {bool parts = true}) {
    asked = 0;
    return Mp3Probe(
      client: MockClient((r) async {
        asked++;
        if (!parts) return http.Response.bytes(file, 200);
        final m = RegExp(r'bytes=(\d+)-(\d+)').firstMatch(r.headers['Range']!)!;
        final from = int.parse(m[1]!);
        final to = (int.parse(m[2]!) + 1).clamp(0, file.length);
        return http.Response.bytes(
          file.sublist(from, to),
          206,
          headers: {'content-range': 'bytes $from-${to - 1}/${file.length}'},
        );
      }),
    );
  }

  test('one bitrate throughout', () async {
    expect(await serving(frames(2000)).evenBitrate('https://x/1'), isTrue);
    expect(asked, 6, reason: 'a few small parts, not the file');
  });

  test('one bitrate, behind a title and a picture', () async {
    final tag = [0x49, 0x44, 0x33, 3, 0, 0, 0, 0, 0x4E, 0x10]; // 10000 bytes
    final file = [...tag, ...List.filled(10000, 0xFF), ...frames(2000)];
    expect(await serving(file).evenBitrate('https://x/1'), isTrue);
  });

  test("an encoder's note that it's constant changes nothing", () async {
    for (final kbps in [128, 64]) {
      final file = [...frame(kbps, note: 'Info'), ...frames(2000)];
      expect(await serving(file).evenBitrate('https://x/1'), isTrue);
    }
  });

  test('one bitrate, but every frame cut a little short', () async {
    final file = frames(2000, pads: false);
    expect(await serving(file).evenBitrate('https://x/1'), isFalse);
  });

  test('variable by its own note', () async {
    for (final note in ['Xing', 'VBRI']) {
      final file = [...frame(128, note: note), ...frames(2000)];
      expect(await serving(file).evenBitrate('https://x/1'), isFalse);
    }
  });

  test('variable without a note', () async {
    final file = [...frames(1200), ...frames(600, kbps: 192)];
    expect(await serving(file).evenBitrate('https://x/1'), isFalse);
  });

  test("can't be told", () async {
    final page = '<html>not found</html>'.codeUnits;
    expect(await serving(page).evenBitrate('https://x/1'), isNull);
    expect(
      await serving(frames(2000), parts: false).evenBitrate('https://x/1'),
      isNull,
      reason: 'a server that only sends whole files',
    );
    final failing = Mp3Probe(
      client: MockClient((_) async => throw http.ClientException('down')),
    );
    expect(await failing.evenBitrate('https://x/1'), isNull);
    expect(
      await Mp3Probe().evenBitrate(r'C:\my\1.mp3'),
      isNull,
      reason: "a listener's own file",
    );
    final silent = Mp3Probe(
      client: MockClient((_) => Completer<http.Response>().future),
      timeout: const Duration(milliseconds: 20),
    );
    expect(await silent.evenBitrate('https://x/1'), isNull);
  });
}
