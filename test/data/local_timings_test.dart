import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tilawa/data/datasources/local/local_timings_source.dart';
import 'package:tilawa/data/mappers/quran_mappers.dart';
import 'package:tilawa/domain/entities/recitation.dart';

void main() {
  test('reads <dir>/<reciter>/<surah>.json made by the STT tool', () async {
    final dir = await Directory.systemTemp.createTemp('tilawa_timings');
    addTearDown(() => dir.delete(recursive: true));
    await Directory('${dir.path}/134').create();
    await File('${dir.path}/134/067.json').writeAsString('''
{"audio": {"url": "https://download.quranicaudio.com/quran/fatih_seferagic//067.mp3", "duration": 417},
 "segments": {"67:1": {"time_from": 0, "time_to": 16260,
   "segments": [[1, 5860, 6860], [2, 6860, 7720]]}}}''');
    final source = LocalTimingsSource(dir: dir);

    final rec = (await source.read(134, 67))!.toEntity();
    expect(rec.sync, SyncQuality.words);
    expect(rec.audioUrl, endsWith('067.mp3'));
    expect(rec.timings.single.segments.first.startMs, 5860);
    expect(await source.read(134, 68), isNull); // none made yet
  });

  test('falls back to timings shipped with the app', () async {
    final asked = <String>[];
    final source = LocalTimingsSource(
      bundle: (key) async {
        asked.add(key);
        if (key != 'assets/timings/134/067.json') throw StateError('none');
        return '{"audio": {"url": "x/067.mp3"}, "segments": {"67:1": '
            '{"time_from": 0, "time_to": 900, "segments": [[1, 0, 900]]}}}';
      },
    );
    expect((await source.read(134, 67))!.toEntity().sync, SyncQuality.words);
    expect(await source.read(134, 1), isNull);
    expect(asked, [
      'assets/timings/134/067.json',
      'assets/timings/134/001.json',
    ]);
  });

  test("the user's own timings win over the shipped ones", () async {
    final dir = await Directory.systemTemp.createTemp('tilawa_timings');
    addTearDown(() => dir.delete(recursive: true));
    await Directory('${dir.path}/134').create();
    await File(
      '${dir.path}/134/067.json',
    ).writeAsString('{"audio": {"url": "mine.mp3"}, "segments": {}}');
    final source = LocalTimingsSource(
      dir: dir,
      bundle: (_) async => '{"audio": {"url": "shipped.mp3"}, "segments": {}}',
    );
    expect((await source.read(134, 67))!.toEntity().audioUrl, 'mine.mp3');
  });
}
