import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tilawa/domain/entities/recitation.dart';
import 'package:tilawa/domain/rules/timeline.dart';
import 'package:tilawa/domain/rules/verse_windows.dart';

VerseTiming _t(int verse, int from, int to) => VerseTiming(
  verseNumber: verse,
  fromMs: from,
  toMs: to,
  segments: [WordSegment(1, from, to)],
);

List<(int, int, int)> _of(List<VerseTiming> t) => [
  for (final x in t) (x.verseNumber, x.fromMs, x.toMs),
];

void main() {
  test('verses sent out of order are put in order (Minshawi, Yaseen)', () {
    final t = inVerseOrder([
      _t(3, 2000, 3000),
      _t(4, 3000, 4000),
      _t(1, 0, 1000),
      _t(2, 1000, 2000),
    ]);
    expect(_of(t), [
      (1, 0, 1000),
      (2, 1000, 2000),
      (3, 2000, 3000),
      (4, 3000, 4000),
    ]);
    expect(t.every((x) => x.segments.isNotEmpty), isTrue);
    for (final x in t) {
      final mid = (x.fromMs + x.toMs) ~/ 2;
      expect(t[verseIndexAt(t, mid)].verseNumber, x.verseNumber);
    }
  });

  test('a window in the wrong place gets the gap it left (67:24-27)', () {
    final t = inVerseOrder([
      _t(24, 668970, 684930),
      _t(25, 684930, 704000),
      _t(26, 652930, 675830),
      _t(27, 729030, 759830),
    ]);
    expect(_of(t)[2], (26, 704000, 729030));
    expect(t[2].segments, isEmpty, reason: 'its words were timed elsewhere');
    expect(t[1].segments, isNotEmpty);
  });

  test('two verses sharing one window share its time (Tunaiji 13)', () {
    final t = inVerseOrder([
      _t(1, 0, 35210),
      _t(2, 0, 35210),
      _t(3, 35210, 63761),
    ]);
    expect(_of(t), [(1, 0, 17605), (2, 17605, 35210), (3, 35210, 63761)]);
  });

  test('a wrong last window follows the verse before it', () {
    final t = inVerseOrder([
      _t(1, 0, 5000),
      _t(2, 5000, 9000),
      _t(3, 100, 900),
    ]);
    expect(t.last.fromMs, 9000);
    expect(t.last.toMs, greaterThan(9000));
  });

  test('a wrong first window shares the next one', () {
    final t = inVerseOrder([
      _t(1, 5000, 6000),
      _t(2, 0, 4000),
      _t(3, 4000, 4500),
      _t(4, 4500, 9000),
    ]);
    expect(_of(t).take(2), [(1, 0, 2000), (2, 2000, 4000)]);
  });

  test('a window that ends before it starts shares the rest (Maher 13)', () {
    final t = inVerseOrder([
      _t(41, 795578, 808913),
      _t(42, 808913, 4196),
      _t(43, 4196, 848160),
    ]);
    expect(_of(t), [
      (41, 795578, 808913),
      (42, 808913, 828536),
      (43, 828536, 848160),
    ]);
    // Its neighbour in the right place: it runs to that one.
    expect(_of(inVerseOrder([_t(1, 0, 0), _t(2, 3000, 5000)])).first, (
      1,
      0,
      3000,
    ));
  });

  test('starts always rise and windows never end first, whatever comes', () {
    final random = Random(7);
    for (var round = 0; round < 3000; round++) {
      final n = 1 + random.nextInt(8);
      final t = inVerseOrder(
        [
          for (var v = 1; v <= n; v++)
            if (random.nextInt(4) case final kind)
              _t(
                v,
                kind == 0 ? random.nextInt(9000) : (v - 1) * 1000,
                kind == 1 ? random.nextInt(9000) : v * 1000,
              ),
        ]..shuffle(random),
      );
      expect(
        [for (final x in t) x.verseNumber],
        [for (var v = 1; v <= n; v++) v],
      );
      for (final x in t) {
        expect(x.toMs, greaterThan(x.fromMs), reason: '${_of(t)}');
      }
      for (var i = 1; i < t.length; i++) {
        expect(t[i].fromMs, greaterThan(t[i - 1].fromMs), reason: '${_of(t)}');
      }
    }
  });
}
