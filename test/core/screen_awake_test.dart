import 'package:flutter_test/flutter_test.dart';
import 'package:tilawa/core/platform/screen_awake.dart';

/// The screen stays on only while reciting with the window showing, and
/// the system is asked only when that changes.
void main() {
  test('only while reciting, showing, and switched on', () {
    for (final enabled in [true, false]) {
      for (final playing in [true, false]) {
        for (final visible in [true, false]) {
          expect(
            ScreenAwake.wanted(
              enabled: enabled,
              playing: playing,
              visible: visible,
            ),
            enabled && playing && visible,
            reason: 'enabled $enabled, playing $playing, visible $visible',
          );
        }
      }
    }
  });

  test('asks the system only on a change', () async {
    final calls = <bool>[];
    final awake = ScreenAwake(backend: (on) async => calls.add(on));
    await awake.set(false); // already off
    await awake.set(true);
    await awake.set(true);
    await awake.set(false);
    expect(calls, [true, false]);
    expect(awake.isOn, isFalse);
  });

  test('a quick on-off waits for the system to answer the on', () async {
    final steps = <String>[];
    final awake = ScreenAwake(
      backend: (on) async {
        steps.add('start $on');
        await Future<void>.delayed(Duration(milliseconds: on ? 30 : 1));
        steps.add('end $on');
      },
    );
    final first = awake.set(true);
    final second = awake.set(false); // before the first has answered
    await Future.wait([first, second]);
    expect(steps, ['start true', 'end true', 'start false', 'end false']);
  });

  test('a system that refuses does not throw', () async {
    final awake = ScreenAwake(backend: (_) async => throw StateError('no'));
    await awake.set(true);
    expect(awake.isOn, isTrue, reason: 'asked; the next change asks again');
  });
}
