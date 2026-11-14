import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tilawa/core/theme/app_theme.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/core/theme/app_typography.dart';
import 'package:tilawa/domain/entities/app_settings.dart';
import 'package:tilawa/domain/repositories/repositories.dart';
import 'package:tilawa/presentation/player/providers/player_actions.dart';
import 'package:tilawa/presentation/providers/app_providers.dart';
import 'package:tilawa/presentation/settings/providers/settings_controller.dart';

void main() {
  // AppTheme loads Google Fonts, which needs the binding.
  TestWidgetsFlutterBinding.ensureInitialized();

  group('themes', () {
    test('an unknown id falls back to Night', () {
      expect(TilawaColors.byId('sepia'), same(TilawaColors.night));
      expect(TilawaColors.byId('mushaf'), same(TilawaColors.mushaf));
    });

    test('ids are unique', () {
      final ids = TilawaColors.all.map((c) => c.id).toList();
      expect(ids.toSet(), hasLength(ids.length));
    });

    test("Qur'an text never inherits the theme's letter spacing", () {
      // Any letter spacing turns off the font's ligatures, which draw
      // the marks (يَٰٓ lost its small alif).
      final body = AppTheme.of(TilawaColors.night).textTheme.bodyMedium!;
      expect(body.letterSpacing, isNot(0), reason: 'the trap is real');
      final quran = body.merge(AppTypography.quran(30));
      expect(quran.letterSpacing, 0);
    });

    test('the palette rides along in the Material theme', () {
      final t = AppTheme.of(TilawaColors.light);
      expect(t.extension<TilawaColors>(), same(TilawaColors.light));
      expect(t.brightness, Brightness.light);
    });

    test('switching animates colours and flips the rest halfway', () {
      final a = TilawaColors.night, b = TilawaColors.mushaf;
      expect(a.lerp(b, 0).background, a.background);
      expect(a.lerp(b, 1).background, b.background);
      expect(a.lerp(b, 0.4).mushafFrame, isFalse);
      expect(a.lerp(b, 0.6).mushafFrame, isTrue);
      expect(a.lerp(b, 0.5).auroraStrength, closeTo(0.5, 1e-9));
    });
  });

  group('floating lyrics', () {
    ProviderContainer make([AppSettings s = const AppSettings()]) {
      final c = ProviderContainer(
        overrides: [settingsRepositoryProvider.overrideWithValue(_Mem(s))],
      );
      addTearDown(c.dispose);
      return c;
    }

    test('opens unlocked the first time, so it can be dragged', () {
      final c = make();
      expect(c.read(overlayProvider), OverlayMode.off);
      c.read(overlayProvider.notifier).toggle();
      expect(c.read(overlayProvider), OverlayMode.unlocked);
    });

    test('the lock is remembered for next time', () {
      final c = make();
      final o = c.read(overlayProvider.notifier)..toggle();
      o.toggleLock();
      expect(c.read(overlayProvider), OverlayMode.locked);
      expect(c.read(settingsProvider).overlayLocked, isTrue);
      o.close();
      o.toggle();
      expect(c.read(overlayProvider), OverlayMode.locked);
      o.toggleLock();
      expect(c.read(overlayProvider), OverlayMode.unlocked);
      expect(c.read(settingsProvider).overlayLocked, isFalse);
    });

    test('the lock hotkey flips the lock, or opens unlocked if off', () {
      final c = make(const AppSettings(overlayLocked: true));
      final o = c.read(overlayProvider.notifier)..lockOrOpen();
      expect(c.read(overlayProvider), OverlayMode.unlocked);
      expect(c.read(settingsProvider).overlayLocked, isFalse);
      o.lockOrOpen();
      expect(c.read(overlayProvider), OverlayMode.locked);
      o.lockOrOpen();
      expect(c.read(overlayProvider), OverlayMode.unlocked);
    });

    test('locking does nothing while off', () {
      final c = make();
      c.read(overlayProvider.notifier).toggleLock();
      expect(c.read(overlayProvider), OverlayMode.off);
      expect(c.read(settingsProvider).overlayLocked, isFalse);
    });

    test('choosing a screen turns it on there, bottom-centre', () {
      final c = make(
        const AppSettings(overlayScreen: 'a', overlayFrame: [1, 2, 300, 100]),
      );
      c.read(overlayProvider.notifier).showOn('b');
      expect(c.read(overlayProvider), OverlayMode.unlocked);
      expect(c.read(settingsProvider).overlayScreen, 'b');
      expect(c.read(settingsProvider).overlayFrame, isEmpty);
    });

    test('choosing a screen while up asks the window to move', () {
      final c = make();
      final o = c.read(overlayProvider.notifier)..toggle();
      final before = c.read(overlayMoveProvider);
      o.showOn('b');
      expect(c.read(overlayMoveProvider), before + 1);
    });

    test('text gets an outline only when the plate is see-through', () {
      const white = Color(0xFFFFFFFF);
      expect(OverlayStyle.outline(white, 0.75), isEmpty);
      expect(OverlayStyle.outline(white, 0), isNotEmpty);
      // Light text gets a dark halo, dark text a light one.
      expect(
        OverlayStyle.outline(white, 0).first.color.computeLuminance(),
        lessThan(0.1),
      );
      expect(
        OverlayStyle.outline(
          const Color(0xFF141416),
          0,
        ).first.color.computeLuminance(),
        greaterThan(0.9),
      );
    });
  });
}

class _Mem implements SettingsRepository {
  _Mem(this.s);
  AppSettings s;
  @override
  AppSettings load() => s;
  @override
  Future<void> save(AppSettings settings) async => s = settings;
}
