import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tilawa/presentation/player/widgets/mode_transition.dart';

void main() {
  group('without a veil (screen not built, window hidden)', () {
    for (final shrinking in [true, false]) {
      test('runs straight through, shrinking: $shrinking', () async {
        final steps = <String>[];
        await ModeTransition().run(
          shrinking: shrinking,
          present: () => steps.add('present'),
          change: () async => steps.add('change'),
        );
        expect(
          steps,
          shrinking ? ['present', 'change'] : ['change', 'present'],
        );
      });
    }
  });

  /// Pumps frames until [run] completes (the fade takes ~0.3 s).
  Future<void> settle(WidgetTester tester, Future<void> run) async {
    var done = false;
    run.then((_) => done = true);
    for (var i = 0; i < 120 && !done; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(done, isTrue);
  }

  Future<ModeTransition> mount(WidgetTester tester, Widget stage) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(home: ModeVeil(child: stage)),
      ),
    );
    return ProviderScope.containerOf(tester.element(find.byWidget(stage)))
        .read(modeTransitionProvider);
  }

  testWidgets('a window change that fails still fades back in', (tester) async {
    for (final shrinking in [true, false]) {
      final transition = await mount(tester, const Text('stage'));
      var presented = false;
      Object? error;
      await settle(
        tester,
        transition
            .run(
              shrinking: shrinking,
              present: () => presented = true,
              change: () async => throw StateError('refused'),
            )
            .catchError((Object e) {
              error = e;
            }),
      );
      expect(error, isStateError);
      expect(presented, isTrue);
      expect(transition.veilOpacity, 1.0, reason: 'stayed at 2% for good');
    }
  });

  testWidgets('the switch happens while the content is faded out', (
    tester,
  ) async {
    final transition = await mount(tester, const Text('stage'));
    final steps = <String>[];
    await settle(
      tester,
      transition.run(
        shrinking: true,
        present: () => steps.add('present at ${transition.veilOpacity}'),
        change: () async => steps.add('change at ${transition.veilOpacity}'),
      ),
    );
    // Faded to the floor (not 0: see _ModeVeilState._faded), then back.
    expect(steps, ['present at 0.02', 'change at 0.02']);
    expect(transition.veilOpacity, 1.0);
  });

  testWidgets('the screen keeps its state through a move', (tester) async {
    final transition = await mount(tester, const _Counter());
    expect(_Counter.created, 1);
    await settle(
      tester,
      transition.run(shrinking: false, present: () {}, change: () async {}),
    );
    expect(_Counter.created, 1, reason: 'rebuilt, not remounted');
  });

  testWidgets('with animations turned off in the OS, nothing fades', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final transition = await mount(tester, const Text('stage'));
    final seen = <double>[];
    await transition.run(
      shrinking: false,
      present: () => seen.add(transition.veilOpacity),
      change: () async => seen.add(transition.veilOpacity),
    );
    expect(seen, [1.0, 1.0]);
  });
}

/// Counts how often its state is created.
class _Counter extends StatefulWidget {
  const _Counter();

  static int created = 0;

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  @override
  void initState() {
    super.initState();
    _Counter.created++;
  }

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}
