import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tilawa/core/platform/window_service.dart';
import 'package:tilawa/presentation/player/providers/player_controller.dart';
import 'package:tilawa/presentation/player/providers/player_state.dart';
import 'package:tilawa/presentation/player/widgets/aurora_background.dart';
import 'package:tilawa/presentation/player/widgets/playback_time.dart';
import 'package:tilawa/presentation/providers/app_providers.dart';

/// While a panel covers the stage, its frosted glass blurs whatever is
/// behind it on every frame. So the things that ask for frames behind it,
/// the playback clock and the aurora, stop asking (documents/performance.md,
/// 2026-11-18). These check that they do, and that they start again.
void main() {
  Widget host(Widget child) => ProviderScope(
    overrides: [
      playerProvider.overrideWith(_Reciting.new),
      windowServiceProvider.overrideWithValue(
        WindowService()..visible.value = true,
      ),
    ],
    child: Directionality(textDirection: TextDirection.ltr, child: child),
  );

  /// Whether anything asked for a frame within the next 40 ms: a running
  /// ticker asks right away, the aurora's paced frames after a short wait.
  Future<bool> wantsFrames(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    return tester.binding.hasScheduledFrame;
  }

  testWidgets('the playback clock stops while covered', (tester) async {
    await tester.pumpWidget(host(const PlaybackTime(child: SizedBox())));
    expect(await wantsFrames(tester), isTrue, reason: 'reciting: ticks');

    await tester.pumpWidget(
      host(const PlaybackTime(running: false, child: SizedBox())),
    );
    expect(await wantsFrames(tester), isFalse, reason: 'covered: still');

    await tester.pumpWidget(host(const PlaybackTime(child: SizedBox())));
    expect(await wantsFrames(tester), isTrue, reason: 'uncovered: ticks');
  });

  testWidgets('the aurora stops under a disabled TickerMode', (tester) async {
    Widget aurora(bool enabled) =>
        host(TickerMode(enabled: enabled, child: const AuroraBackground()));
    // Its frames wait on a timer, so a frame is seldom scheduled at any
    // one moment: ask its pacer instead.
    bool drifting() =>
        (tester.state(find.byType(AuroraBackground)) as dynamic).drifting
            as bool;

    await tester.pumpWidget(aurora(true));
    expect(drifting(), isTrue);

    await tester.pumpWidget(aurora(false));
    expect(drifting(), isFalse, reason: 'covered: still');
    expect(await wantsFrames(tester), isFalse);

    await tester.pumpWidget(aurora(true));
    expect(drifting(), isTrue, reason: 'uncovered: drifts again');
  });
}

/// A player that is reciting, with nothing behind it.
class _Reciting extends PlayerController {
  @override
  PlayerState build() =>
      const PlayerState(surah: 1, reciterId: 7, loading: false, playing: true);
}
