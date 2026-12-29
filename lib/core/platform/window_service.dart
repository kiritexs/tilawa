import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:screen_retriever/screen_retriever.dart';
import 'package:window_manager/window_manager.dart';

import 'package:tilawa/core/platform/window_switcher.dart';

/// A side or corner of the window, to resize it from.
enum WindowEdge {
  top,
  bottom,
  left,
  right,
  topLeft,
  topRight,
  bottomLeft,
  bottomRight,
}

/// One monitor, as the overlay menu needs it.
class ScreenInfo {
  const ScreenInfo({
    required this.id,
    required this.number,
    required this.pixels,
    required this.primary,
    required this.workArea,
    required this.scale,
  });

  final String id;

  /// 1-based, in the order Windows lists the screens.
  final int number;

  /// The real resolution, e.g. 2560×1440.
  final Size pixels;

  /// The main display.
  final bool primary;

  /// The area outside the taskbar, in this screen's own logical pixels.
  final Rect workArea;

  /// From this screen's units to the space all screens share: its display
  /// scaling (1.5 = 150%) on Windows, where each screen has its own logical
  /// pixels; 1 on macOS and Linux, where they already share one space.
  final double scale;

  /// [workArea] in the space all screens share.
  Rect get physical => Rect.fromLTRB(
    workArea.left * scale,
    workArea.top * scale,
    workArea.right * scale,
    workArea.bottom * scale,
  );
}

/// The app's one window: frameless, two sizes, closes to the tray.
class WindowService with WindowListener, ScreenListener {
  static const fullSize = Size(440, 580);
  static const miniSize = Size(460, 176);
  static const _minFull = Size(360, 420);
  static const _minMini = Size(320, 140);
  static const overlaySize = Size(880, 170);
  static const _minOverlay = Size(320, 90);

  /// Where the normal window was before the overlay, to put it back: on
  /// which screen, where on it, and in which size.
  ({ScreenInfo screen, Rect frame, bool mini})? _beforeOverlay;
  bool _mini = false;

  /// The size changed while the window was minimized, when Windows ignores
  /// it: set once it's back.
  bool _sizeOnRestore = false;

  /// False while the window sits in the tray; animations pause on it.
  final visible = ValueNotifier<bool>(false);

  /// Ticks shortly after the window was dragged or resized (on Windows,
  /// with the mouse only). The floating lyrics' place is saved on it: a
  /// sign-out ends Tilawa without a chance to save anything more.
  final settled = ValueNotifier<int>(0);
  Timer? _settle;

  /// Ticks when a monitor is plugged in or removed, so lists of screens
  /// (the tray's "Floating lyrics on" menu) can be rebuilt. On Linux the
  /// tray menu opens without telling the app, so it can't refresh then.
  final screensChanged = ValueNotifier<int>(0);

  /// Tilawa was started again while running (Windows): its window has been
  /// brought up already.
  VoidCallback? onOpenedAgain;

  Future<void> init({
    required bool mini,
    required bool alwaysOnTop,
    required Color background,
    bool show = true,
  }) async {
    await windowManager.ensureInitialized();
    _mini = mini;
    final size = mini ? miniSize : fullSize;
    await windowManager.waitUntilReadyToShow(
      WindowOptions(
        title: 'Tilawa',
        size: size,
        minimumSize: mini ? _minMini : _minFull,
        center: true,
        titleBarStyle: TitleBarStyle.hidden,
        windowButtonVisibility: false,
        alwaysOnTop: alwaysOnTop,
        backgroundColor: Platform.isLinux
            ? const Color(0x00000000)
            : background,
      ),
      () async {
        await windowManager.setPreventClose(true);
        if (Platform.isLinux) {
          await windowManager.setAsFrameless();
          await windowManager.setBackgroundColor(const Color(0x00000000));
        }
        if (!show) return; // starts in the tray
        await windowManager.show();
        await windowManager.focus();
        visible.value = true;
      },
    );
    windowManager.addListener(this);
    screenRetriever.addListener(this);
    _native.setMethodCallHandler((call) async {
      if (call.method == 'openedAgain') onOpenedAgain?.call();
    });
  }

  Future<void> show() async {
    await windowManager.show();
    await windowManager.focus();
    visible.value = true;
  }

  Future<void> hide() async {
    await windowManager.hide();
    visible.value = false;
    // On macOS a hidden window leaves Tilawa the active app; hiding the app
    // gives focus back to the one the user was in.
    if (Platform.isMacOS) await _optional(() => _native.invokeMethod('hideApp'));
  }

  /// What window_manager can't do: macos/Runner/MainFlutterWindow.swift,
  /// windows/runner/flutter_window.cpp.
  static const _native = MethodChannel('tilawa/window');

  Future<void> toggle() async {
    final shown = await windowManager.isVisible();
    // Shown but buried under other windows → bring it up, don't hide it.
    // Not on Linux: there the hotkey works by grabbing the key, and while
    // the grab lasts the window loses focus, so a window in front read as
    // buried and the show/hide hotkey never hid it (2026-11-29).
    final focused =
        shown && (Platform.isLinux || await windowManager.isFocused());
    if (shown && focused) {
      await hide();
    } else {
      await show();
    }
  }

  Future<bool> get isMinimized => windowManager.isMinimized();

  Future<void> setMini(bool mini) async {
    _mini = mini;
    _sizeOnRestore = await isMinimized;
    if (_sizeOnRestore) return;
    final min = mini ? _minMini : _minFull;
    final size = mini ? miniSize : fullSize;
    final at = await overlayPlacement();
    final screen = await _screenFor(at.screenId);
    await windowManager.setMinimumSize(min);
    await windowManager.setSize(size);
    // It grows down and to the right: near the screen's edge the player's
    // controls ended up below it.
    final frame = at.frame.topLeft & size;
    final area = screen.workArea.size;
    if (frame.right > area.width || frame.bottom > area.height) {
      await _placeRect(screen, frame, min: min);
    }
  }

  Future<void> setAlwaysOnTop(bool v) => windowManager.setAlwaysOnTop(v);
  Future<void> startDragging() => windowManager.startDragging();

  /// Hands the drag to the system, which resizes from [edge] until the
  /// mouse button is released.
  Future<void> startResizing([WindowEdge edge = WindowEdge.bottomRight]) =>
      windowManager.startResizing(switch (edge) {
        WindowEdge.top => ResizeEdge.top,
        WindowEdge.bottom => ResizeEdge.bottom,
        WindowEdge.left => ResizeEdge.left,
        WindowEdge.right => ResizeEdge.right,
        WindowEdge.topLeft => ResizeEdge.topLeft,
        WindowEdge.topRight => ResizeEdge.topRight,
        WindowEdge.bottomLeft => ResizeEdge.bottomLeft,
        WindowEdge.bottomRight => ResizeEdge.bottomRight,
      });

  /// Floating lyrics: frameless and see-through, above every window, out of
  /// the taskbar and Alt+Tab, near the bottom of the screen. Shown without
  /// taking focus from whatever the user is doing (a minimized window has to
  /// be restored first, which does take it).
  ///
  /// [screenId] picks the monitor (see [screens]); empty or unplugged means
  /// the one Tilawa's window is on. [frame] is where it was left on that
  /// screen (see [overlayPlacement]); null = bottom-centre.
  Future<void> enterOverlay({required String screenId, Rect? frame}) async {
    final late = _sizeOnRestore;
    _sizeOnRestore = false;
    await _unminimize();
    if (late) await setMini(_mini);
    _beforeOverlay = await _here(_mini);
    final screen = await _screenFor(screenId);
    if (Platform.isMacOS) {
      // window_manager's setAsFrameless makes a macOS window opaque, which
      // would put the lyrics on a black plate. The title bar is already
      // hidden; this keeps it so and the window non-opaque.
      await windowManager.setTitleBarStyle(
        TitleBarStyle.hidden,
        windowButtonVisibility: false,
      );
      // On every Space and over other apps' full screen, like subtitles.
      // Natively: it also drops the Dock icon meanwhile, which macOS
      // requires for that (window_manager's setVisibleOnAllWorkspaces and
      // setSkipTaskbar left the lyrics behind on the desktop).
      await _native.invokeMethod('floatEverywhere', true);
    } else {
      await windowManager.setAsFrameless();
    }
    // After the title bar style, which turns the shadow back on.
    await _optional(() => windowManager.setHasShadow(false));
    await windowManager.setBackgroundColor(const Color(0x00000000));
    // On macOS floatEverywhere owns the Dock icon and the level:
    // setSkipTaskbar would switch the activation policy under it, and
    // setAlwaysOnTop's floating level is below other apps' full screen.
    if (!Platform.isMacOS) {
      if (Platform.isWindows) {
        setInWindowSwitcher(await windowManager.getId(), shown: false);
        // Out of the taskbar and Alt+Tab, Windows minimizes a window to a
        // stub of a title bar in the screen's corner.
        await windowManager.setMinimizable(false);
      }
      await windowManager.setSkipTaskbar(true);
      await windowManager.setAlwaysOnTop(true);
    }
    await windowManager.setMinimumSize(_minOverlay);
    // Through _placeRect, not one setBounds: on Windows the window must
    // reach the target screen and be rescaled before its final bounds.
    if (frame != null) {
      await _placeRect(screen, frame, min: _minOverlay, maxHeight: 0.5);
    } else {
      await _placeOn(screen, overlaySize);
    }
    // window_manager's show() takes focus on macOS and Windows, whatever it
    // is told; the next keys would go to the lyrics, not to the user's app.
    if (Platform.isMacOS) {
      await _native.invokeMethod('showInactive');
    } else if (Platform.isWindows) {
      showWithoutFocus(await windowManager.getId());
    } else {
      await windowManager.show(inactive: true);
    }
    visible.value = true;
  }

  /// A minimized window has no place of its own: Windows puts it at
  /// -32000, -32000 and ignores where it's told to go. Taken for where the
  /// player was, that left it off every screen until a restart.
  Future<void> _unminimize() async {
    if (!await windowManager.isMinimized()) return;
    await windowManager.restore();
    for (var i = 0; i < 30 && await windowManager.isMinimized(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 16));
    }
  }

  /// Every connected monitor, in Windows' order.
  Future<List<ScreenInfo>> screens() async {
    final all = await screenRetriever.getAllDisplays();
    final primary = await screenRetriever.getPrimaryDisplay();
    return [
      for (final (i, d) in all.indexed)
        _info(i, d, isPrimary: d.id == primary.id && d.name == primary.name),
    ];
  }

  ScreenInfo _info(int i, Display d, {required bool isPrimary}) {
    final scale = (d.scaleFactor ?? 1).toDouble();
    return ScreenInfo(
      id: d.id.isNotEmpty ? d.id : (d.name ?? 'screen-$i'),
      number: i + 1,
      pixels: Size(
        (d.size.width * scale).roundToDouble(),
        (d.size.height * scale).roundToDouble(),
      ),
      primary: isPrimary,
      workArea: (d.visiblePosition ?? Offset.zero) & (d.visibleSize ?? d.size),
      scale: _sharedScale(scale),
    );
  }

  /// Moves the floating lyrics to [screenId], keeping their size.
  Future<void> moveOverlayTo(String screenId) async {
    final screen = await _screenFor(screenId);
    await _placeOn(screen, await windowManager.getSize());
  }

  /// Which screen the window (the overlay, mostly) is on and where,
  /// relative to that screen's work area in its own logical pixels, so it
  /// survives restarts and screens being rearranged.
  Future<({String screenId, Rect frame})> overlayPlacement() async {
    final all = await screens();
    final screen = await _screenUnderWindow(all);
    final k = _windowScale() / screen.scale;
    final b = await windowManager.getBounds();
    final origin = screen.physical.topLeft / screen.scale;
    return (
      screenId: screen.id,
      frame: Rect.fromLTWH(
        b.left * k - origin.dx,
        b.top * k - origin.dy,
        b.width * k,
        b.height * k,
      ),
    );
  }

  /// The screen after the one the window is on now, wrapping round; null
  /// with a single screen.
  Future<String?> nextScreenId() async {
    final all = await screens();
    if (all.length < 2) return null;
    final here = all.indexOf(await _screenUnderWindow(all));
    return all[(here + 1) % all.length].id;
  }

  Future<ScreenInfo> _screenFor(String id) async {
    final all = await screens();
    return all.where((s) => s.id == id).firstOrNull ??
        await _screenUnderWindow(all);
  }

  /// The screen holding the centre of the window (or of where the normal
  /// window was, while the overlay is up); the first one if none does.
  Future<ScreenInfo> _screenUnderWindow(List<ScreenInfo> all) async {
    final b = await windowManager.getBounds();
    final centre = b.center * _windowScale();
    return all.where((s) => s.physical.contains(centre)).firstOrNull ??
        all.first;
  }

  /// Bottom-centre of [screen], like subtitles.
  Future<void> _placeOn(ScreenInfo screen, Size size) {
    final area = screen.workArea;
    return _placeRect(
      screen,
      Rect.fromLTWH(
        (area.width - size.width) / 2,
        area.height - size.height - 40,
        size.width,
        size.height,
      ),
      min: _minOverlay,
      maxHeight: 0.5,
    );
  }

  /// Puts the window at [frame] (relative to [screen]'s work area, in its
  /// logical pixels), pulled back inside the screen if it hangs off. No
  /// smaller than [min], nor taller than [maxHeight] of the work area.
  /// [exact]: as it was, for a place it already had on this same screen.
  ///
  /// window_manager converts coordinates with the scale of the screen the
  /// window is on *now*, while [ScreenInfo] is in the target screen's own
  /// scale. So: hop onto the target first, wait for Windows to rescale
  /// the window, then set the final bounds in that screen's units.
  Future<void> _placeRect(
    ScreenInfo screen,
    Rect frame, {
    required Size min,
    double maxHeight = 1,
    bool exact = false,
  }) async {
    final area = screen.workArea;
    final w = frame.width.clamp(min.width, math.max(min.width, area.width));
    final h = frame.height.clamp(
      min.height,
      math.max(min.height, area.height * maxHeight),
    );
    final topLeft = exact
        ? area.topLeft + frame.topLeft
        : Offset(
            area.left + frame.left.clamp(0, math.max(0, area.width - w)),
            area.top + frame.top.clamp(0, math.max(0, area.height - h)),
          );
    await windowManager.setPosition(topLeft * screen.scale / _windowScale());
    for (
      var i = 0;
      i < 20 && (_windowScale() - screen.scale).abs() > 0.01;
      i++
    ) {
      await Future<void>.delayed(const Duration(milliseconds: 16));
    }
    await windowManager.setBounds(topLeft & Size(w.toDouble(), h.toDouble()));
  }

  /// See [ScreenInfo.scale]: only Windows converts per screen.
  static double _sharedScale(double s) => Platform.isWindows ? s : 1;

  double _windowScale() =>
      _sharedScale(PlatformDispatcher.instance.views.first.devicePixelRatio);

  /// Calls that some platforms don't implement (click-through and shadows
  /// on Linux): skipped there, so the rest of the change still happens.
  static Future<void> _optional(Future<void> Function() call) async {
    try {
      await call();
    } on MissingPluginException {
      // not on this platform
    }
  }

  /// Linux (window_manager) can't let clicks through a window.
  bool get canClickThrough => !Platform.isLinux;

  /// macOS (window_manager) can't start a resize from a corner grip.
  bool get canResizeFromCorner => !Platform.isMacOS;

  /// Clicks pass through the overlay to the windows below while locked.
  Future<void> setClickThrough(bool on) async {
    await _optional(() => windowManager.setIgnoreMouseEvents(on));
    // On Windows, click-through makes the window layered, and a layered
    // window draws nothing until its alpha is set.
    if (on && Platform.isWindows) await windowManager.setOpacity(1);
  }

  /// Where the cursor is, from the window's top-left corner, in the
  /// window's logical pixels. For a window that lets clicks through, which
  /// gets no mouse events.
  Future<Offset> cursorInWindow() async {
    if (Platform.isMacOS) {
      // Asked of the window itself: screen_retriever and window_manager
      // flip macOS's bottom-up coordinates against different screens, so
      // they disagree when the screens differ in height.
      final p = await _native.invokeMapMethod<String, double>('cursorInWindow');
      return Offset(p?['dx'] ?? -1, p?['dy'] ?? -1);
    }
    final cursor = await screenRetriever.getCursorScreenPoint();
    final bounds = await windowManager.getBounds();
    return cursor - bounds.topLeft;
  }

  /// Back to the normal window, where and how it was.
  Future<void> exitOverlay({
    required bool mini,
    required bool alwaysOnTop,
    required Color background,
  }) async {
    await _unminimize();
    await _optional(() => windowManager.setIgnoreMouseEvents(false));
    if (Platform.isMacOS) await _native.invokeMethod('floatEverywhere', false);
    if (Platform.isLinux) {
      await windowManager.setAsFrameless();
      await windowManager.setBackgroundColor(const Color(0x00000000));
    } else {
      await windowManager.setTitleBarStyle(
        TitleBarStyle.hidden,
        windowButtonVisibility: false,
      );
      await windowManager.setBackgroundColor(background);
    }
    if (Platform.isWindows) {
      setInWindowSwitcher(await windowManager.getId(), shown: true);
      await windowManager.setMinimizable(true);
    }
    if (!Platform.isMacOS) await windowManager.setSkipTaskbar(false);
    await windowManager.setAlwaysOnTop(alwaysOnTop);
    final min = mini ? _minMini : _minFull;
    await windowManager.setMinimumSize(min);

    // Its screen may be gone, or scaled differently from the lyrics': placed
    // like they are, not at the old numbers. The mini view can have been
    // switched from the tray meanwhile: then its place stays, not its size.
    final before = _beforeOverlay ?? await _here(!mini);
    _mini = mini;
    final same = before.mini == mini;
    final screen = await _screenFor(before.screen.id);
    await _placeRect(
      screen,
      same ? before.frame : before.frame.topLeft & (mini ? miniSize : fullSize),
      min: min,
      // Against an edge, or half over it, is where some people keep it.
      exact:
          same &&
          screen.id == before.screen.id &&
          screen.workArea == before.screen.workArea &&
          screen.scale == before.screen.scale,
    );
    await show();
  }

  Future<({ScreenInfo screen, Rect frame, bool mini})> _here(bool mini) async {
    final at = await overlayPlacement();
    return (screen: await _screenFor(at.screenId), frame: at.frame, mini: mini);
  }

  Future<void> destroy() async {
    _settle?.cancel();
    windowManager.removeListener(this);
    screenRetriever.removeListener(this);
    await windowManager.setPreventClose(false);
    await windowManager.destroy();
  }

  @override
  void onWindowClose() => hide();

  @override
  void onWindowMove() => _settling();

  @override
  void onWindowResize() => _settling();

  void _settling() {
    _settle?.cancel();
    _settle = Timer(const Duration(milliseconds: 600), () => settled.value++);
  }

  @override
  void onWindowMinimize() => visible.value = false;

  @override
  void onWindowRestore() {
    visible.value = true;
    if (_sizeOnRestore) unawaited(setMini(_mini));
  }

  @override
  void onWindowFocus() => visible.value = true;

  @override
  void onScreenEvent(String eventName) => screensChanged.value++;

  /// Shown or hidden from outside Dart: on Linux a second launch brings the
  /// window up natively, and focus may not follow (KWin can refuse it), so
  /// "focus" alone would leave the lyrics paused.
  @override
  void onWindowEvent(String eventName) {
    if (eventName == 'show') visible.value = true;
    if (eventName == 'hide') visible.value = false;
  }
}
