import 'dart:convert';
import 'dart:io';

import 'package:tilawa/data/models/quran_dtos.dart';

/// Word timings made by forced alignment (the STT tool in `tool/stt`,
/// `align.py`), one file per recording, `<reciterId>/<surah:03>.json`, in
/// Tarteel QUL's surah_segments shape (same reader as QUL). Lets reciters
/// without published timings (Fatih Seferagic) get word-by-word sync.
///
/// Two places, first hit wins:
/// 1. [dir]: timings the user made on their own machine (where
///    `align.py` writes by default; see bootstrap's `userTimingsDir`);
/// 2. [bundle]: timings shipped with the app (`assets/timings/...`).
class LocalTimingsSource {
  LocalTimingsSource({this.dir, this.bundle});

  final Directory? dir;

  /// Reads a bundled asset by key; throws when there is none.
  final Future<String> Function(String key)? bundle;

  static String fileName(int reciterId, int surah) =>
      '$reciterId/${surah.toString().padLeft(3, '0')}.json';

  Future<AudioFileDto?> read(int reciterId, int surah) async {
    final name = fileName(reciterId, surah);
    return await _fromDir(name) ?? await _fromBundle(name);
  }

  Future<AudioFileDto?> _fromDir(String name) async {
    final d = dir;
    if (d == null) return null;
    final f = File(
      '${d.path}${Platform.pathSeparator}'
      '${name.replaceAll('/', Platform.pathSeparator)}',
    );
    try {
      if (!f.existsSync()) return null;
      return _parse(await f.readAsString());
    } catch (_) {
      return null; // unreadable file: try the next source
    }
  }

  Future<AudioFileDto?> _fromBundle(String name) async {
    final load = bundle;
    if (load == null) return null;
    try {
      return _parse(await load('assets/timings/$name'));
    } catch (_) {
      return null; // not shipped for this recording
    }
  }

  AudioFileDto _parse(String json) =>
      AudioFileDto.fromQul(jsonDecode(json) as Map<String, dynamic>);
}
