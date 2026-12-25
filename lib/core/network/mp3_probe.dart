import 'dart:async';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// Tells whether an MP3 on a server keeps to one bitrate throughout, from a
/// few kilobytes of it. Then a moment's place in the file can be calculated;
/// otherwise a player has to read up to it.
class Mp3Probe {
  Mp3Probe({http.Client? client, this.timeout = const Duration(seconds: 3)})
    : _client = client ?? http.Client();

  final http.Client _client;
  final Duration timeout;

  static const _head = 4096;

  /// Room for three frames at any bitrate, wherever it starts.
  static const _sample = 6144;
  static const _places = [0.15, 0.35, 0.55, 0.75, 0.95];

  /// Null when it can't be told: no answer in time, or not an MP3 that can
  /// be read in parts.
  Future<bool?> evenBitrate(String url) async {
    try {
      return await _probe(Uri.parse(url)).timeout(timeout);
    } catch (_) {
      return null; // an Error too: a path isn't something http can ask for
    }
  }

  Future<bool?> _probe(Uri url) async {
    var head = await _read(url, 0, _head);
    if (head == null) return null;
    final audio = id3Length(head.bytes);
    if (audio > 0) head = await _read(url, audio, _head);
    if (head == null) return null;
    if (saysVariable(head.bytes)) return false;
    // The last one: an encoder's note, in the first, has its own bitrate.
    final first = mp3Frames(head.bytes).lastOrNull;
    if (first == null) return null;
    final size = head.size;
    final samples = await Future.wait([
      for (final p in _places)
        _read(url, audio + ((size - audio) * p).floor(), _sample),
    ]);
    for (final s in samples) {
      if (s == null) return null;
      final frames = mp3Frames(s.bytes);
      // A file shorter than the samples has nothing worth calculating.
      if (frames.isEmpty) return null;
      if (frames.any((f) => f.kbps != first.kbps || f.hz != first.hz)) {
        return false;
      }
      // Frames cut a byte short, all of them, are 4 s after half an hour
      // (Muhammad Jibreel's recordings).
      final length = frames.fold(0, (sum, f) => sum + f.length);
      if ((length - frames.length * first.exactLength).abs() >= 2) return false;
    }
    return true;
  }

  Future<({Uint8List bytes, int size})?> _read(
    Uri url,
    int from,
    int length,
  ) async {
    final res = await _client.send(
      http.Request('GET', url)
        ..headers['Range'] = 'bytes=$from-${from + length - 1}',
    );
    final size = int.tryParse(
      res.headers['content-range']?.split('/').last ?? '',
    );
    if (res.statusCode != 206 || size == null) {
      // The whole recording may be on its way: let go of it.
      unawaited(res.stream.listen(null).cancel());
      return null;
    }
    return (bytes: await res.stream.toBytes(), size: size);
  }
}

typedef Mp3Frame = ({int kbps, int hz, int length});

extension on Mp3Frame {
  /// In bytes. Real frames are whole: most a byte longer than others, so
  /// that together they keep to this.
  double get exactLength => (hz >= 32000 ? 144 : 72) * kbps * 1000 / hz;
}

/// The length of the ID3v2 tag (title, picture) in front of the audio.
int id3Length(Uint8List b) {
  if (b.length < 10 || b[0] != 0x49 || b[1] != 0x44 || b[2] != 0x33) return 0;
  return 10 + (b[6] << 21 | b[7] << 14 | b[8] << 7 | b[9]);
}

/// The first frame carries an encoder's note that the bitrate varies.
bool saysVariable(Uint8List b) {
  final start = String.fromCharCodes(b.take(400));
  return start.contains('Xing') || start.contains('VBRI');
}

const _mpeg1 = [
  0,
  32,
  40,
  48,
  56,
  64,
  80,
  96,
  112,
  128,
  160,
  192,
  224,
  256,
  320,
];
const _mpeg2 = [0, 8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160];

/// The Layer III frames in [b], which may start and end inside one. A frame
/// counts when another follows right where it ends: two bytes of sound can
/// look like a frame's start.
List<Mp3Frame> mp3Frames(Uint8List b) {
  final out = <Mp3Frame>[];
  var i = 0;
  while (i + 4 <= b.length) {
    final f = _frameAt(b, i);
    if (f != null && _frameAt(b, i + f.length) != null) {
      out.add(f);
      i += f.length;
    } else {
      i++;
    }
  }
  return out;
}

Mp3Frame? _frameAt(Uint8List b, int i) {
  if (i + 4 > b.length || b[i] != 0xFF || b[i + 1] & 0xE6 != 0xE2) return null;
  final version = b[i + 1] >> 3 & 3; // 3: MPEG 1, 2: MPEG 2, 0: MPEG 2.5
  final rate = b[i + 2] >> 4;
  final sampling = b[i + 2] >> 2 & 3;
  if (version == 1 || rate == 0 || rate == 15 || sampling == 3) return null;
  final one = version == 3;
  final kbps = (one ? _mpeg1 : _mpeg2)[rate];
  final hz =
      const [44100, 48000, 32000][sampling] ~/
      (one ? 1 : (version == 2 ? 2 : 4));
  final padding = b[i + 2] >> 1 & 1;
  return (
    kbps: kbps,
    hz: hz,
    length: (one ? 144 : 72) * kbps * 1000 ~/ hz + padding,
  );
}
