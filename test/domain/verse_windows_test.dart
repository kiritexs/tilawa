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

  test('starts always rise, whatever comes in', () {
    final t = inVerseOrder([
      _t(5, 10, 20),
      _t(1, 500, 600),
      _t(2, 400, 500),
      _t(3, 9000, 9500),
      _t(4, 0, 0),
      _t(4, 7, 7),
    ]);
    expect([for (final x in t) x.verseNumber], [1, 2, 3, 4, 5]);
    for (var i = 1; i < t.length; i++) {
      expect(t[i].fromMs, greaterThan(t[i - 1].fromMs), reason: '${_of(t)}');
    }
  });
}
