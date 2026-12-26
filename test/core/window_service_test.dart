import 'dart:ffi' show nullptr;
import 'dart:io';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tilawa/core/platform/window_service.dart';
import 'package:win32/win32.dart';

/// Where the window goes, against a stand-in for Windows: it moves the
/// window as told, but a minimized one is at -32000, -32000 and stays there
/// until it's restored (seen on the real thing, 2026-12-23).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  if (!Platform.isWindows) return; // each system counts its pixels its way
  final scale = PlatformDispatcher.instance.views.first.devicePixelRatio;
  late WindowService window;
  late Rect bounds;
  late bool minimized;
  late Size workArea;
  late int hwnd; // a real one, never shown

  Future<void> toLyrics() => window.enterOverlay(screenId: '');
  Future<void> back({bool mini = false}) => window.exitOverlay(
    mini: mini,
    alwaysOnTop: false,
    background: const Color(0xFF000000),
  );

  setUp(() {
    window = WindowService();
    bounds = const Rect.fromLTWH(300, 200, 440, 580);
    minimized = false;
    workArea = const Size(1920, 1040);
    hwnd = CreateWindowEx(
      WS_EX_ACCEPTFILES, TEXT('STATIC'), nullptr, WS_OVERLAPPEDWINDOW, //
      0, 0, 10, 10, NULL, NULL, NULL, nullptr,
    );
    addTearDown(() => DestroyWindow(hwnd));
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    Map<String, Object?> display() => {
      'id': 'one',
      'name': 'One',
      'size': {'width': 1920.0, 'height': 1080.0},
      'visiblePosition': {'dx': 0.0, 'dy': 0.0},
      'visibleSize': {'width': workArea.width, 'height': workArea.height},
      'scaleFactor': scale,
    };
    messenger
      ..setMockMethodCallHandler(const MethodChannel('window_manager'), (
        call,
      ) async {
        switch (call.method) {
          case 'getId':
            return hwnd;
          case 'isMinimized':
            return minimized;
          case 'restore':
            minimized = false;
          case 'getBounds':
            final b = minimized
                ? const Rect.fromLTWH(-32000, -32000, 160, 28)
                : bounds;
            return {
              'x': b.left,
              'y': b.top,
              'width': b.width,
              'height': b.height,
            };
          case 'setBounds' when !minimized:
            final a = call.arguments as Map;
            bounds = Rect.fromLTWH(
              (a['x'] as double?) ?? bounds.left,
              (a['y'] as double?) ?? bounds.top,
              (a['width'] as double?) ?? bounds.width,
              (a['height'] as double?) ?? bounds.height,
            );
        }
        return null;
      })
      ..setMockMethodCallHandler(
        const MethodChannel('dev.leanflutter.plugins/screen_retriever'),
        (call) async => switch (call.method) {
          'getAllDisplays' => {
            'displays': [display()],
          },
          _ => display(),
        },
      );
  });

  test('the lyrics are out of Alt+Tab, the player is in it', () async {
    int style() => GetWindowLongPtr(hwnd, GWL_EXSTYLE);
    final was = style();
    expect(was & WS_EX_TOOLWINDOW, 0);
    await toLyrics();
    expect(style(), was | WS_EX_TOOLWINDOW);
    await back();
    expect(style(), was);
  });

  group('after the lyrics the player is back', () {
    test('where it was', () async {
      final was = bounds;
      await toLyrics();
      expect(bounds.size, WindowService.overlaySize);
      await back();
      expect(bounds, was);
    });

    test('where it was, against an edge or over it', () async {
      for (final was in const [
        Rect.fromLTWH(-8, 200, 440, 580), // the invisible border
        Rect.fromLTWH(1488, 468, 440, 580),
        Rect.fromLTWH(1720, 200, 440, 580),
      ]) {
        bounds = was;
        await toLyrics();
        await back();
        expect(bounds, was);
      }
    });

    test('on the screen, if that is smaller now', () async {
      bounds = const Rect.fromLTWH(1480, 460, 440, 580);
      await toLyrics();
      workArea = const Size(1280, 680);
      await back();
      expect(bounds, const Rect.fromLTWH(840, 100, 440, 580));
    });

    test('where it was, when it was minimized', () async {
      final was = bounds;
      minimized = true;
      await toLyrics();
      await back();
      expect(bounds, was);
    });

    test('in its size, when the lyrics were minimized', () async {
      final was = bounds;
      await toLyrics();
      minimized = true;
      await back();
      expect(minimized, isFalse);
      expect(bounds, was);
    });

    test('in the mini size, when that was chosen meanwhile', () async {
      await toLyrics();
      await back(mini: true);
      expect(bounds, const Offset(300, 200) & WindowService.miniSize);
    });
  });

  group('the mini view chosen while minimized', () {
    setUp(() async {
      minimized = true;
      await window.setMini(true);
      expect(minimized, isTrue, reason: "doesn't bring the window up");
    });

    test('has its size once the window is back', () async {
      minimized = false;
      window.onWindowRestore();
      await pumpEventQueue();
      expect(bounds.size, WindowService.miniSize);
    });

    test('has its size after the lyrics too', () async {
      await toLyrics();
      window.onWindowRestore(); // the event, late
      await pumpEventQueue();
      expect(bounds.size, WindowService.overlaySize);
      await back(mini: true);
      expect(bounds.size, WindowService.miniSize);
    });
  });

  test('the full view chosen near the corner stays on the screen', () async {
    bounds = const Offset(1400, 860) & WindowService.miniSize;
    await window.setMini(false);
    expect(bounds, const Rect.fromLTWH(1400, 460, 440, 580));
  });
}
