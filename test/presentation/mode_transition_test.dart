import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tilawa/presentation/player/widgets/mode_transition.dart';

void main() {
  group('without a veil (screen not built, window hidden)', () {
    for (final presentFirst in [true, false]) {
      test('runs straight through, presentFirst: $presentFirst', () async {
        final steps = <String>[];
        await ModeTransition().run(
          presentFirst: presentFirst,
          present: () => steps.add('present'),
          change: () async => steps.add('change'),
        );
        expect(
          steps,
          presentFirst ? ['present', 'change'] : ['change', 'present'],
        );
      });
    }
  });

  testWidgets('the switch happens while the content is faded out', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: ModeVeil(child: Text('stage'))),
      ),
    );
    final transition = ProviderScope.containerOf(
      tester.element(find.text('stage')),
    ).read(modeTransitionProvider);
    // The veil's own fade (MaterialApp has others), read without the
    // tester so it can be checked mid-pump.
    final fade = tester
        .widget<FadeTransition>(
          find
              .descendant(
                of: find.byType(ModeVeil),
                matching: find.byType(FadeTransition),
              )
              .first,
        )
        .opacity;
    double opacity() => fade.value;

    final steps = <String>[];
    var done = false;
    transition
        .run(
          presentFirst: true,
          present: () => steps.add('present at ${opacity()}'),
          change: () async => steps.add('change at ${opacity()}'),
        )
        .then((_) => done = true);
    for (var i = 0; i < 100 && !done; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }

    expect(done, isTrue);
    // Faded to the floor (not 0: see ModeVeil._faded), then back.
    expect(steps, ['present at 0.02', 'change at 0.02']);
    expect(opacity(), 1.0);
  });

  testWidgets('with animations turned off in the OS, nothing fades', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: ModeVeil(child: Text('stage'))),
      ),
    );
    final transition = ProviderScope.containerOf(
      tester.element(find.text('stage')),
    ).read(modeTransitionProvider);
    // The veil's own fade (MaterialApp has others), read without the
    // tester so it can be checked mid-pump.
    final fade = tester
        .widget<FadeTransition>(
          find
              .descendant(
                of: find.byType(ModeVeil),
                matching: find.byType(FadeTransition),
              )
              .first,
        )
        .opacity;
    double opacity() => fade.value;

    final seen = <double>[];
    await transition.run(
      presentFirst: false,
      present: () => seen.add(opacity()),
      change: () async => seen.add(opacity()),
    );
    expect(seen, [1.0, 1.0]);
  });
}
