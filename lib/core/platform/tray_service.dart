import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:tray_manager/tray_manager.dart';

/// One tray menu row. `null` [onClick] renders a disabled label.
class TrayEntry {
  const TrayEntry(this.label, {this.onClick, this.checked}) : children = null;
  const TrayEntry.separator()
    : label = null,
      onClick = null,
      checked = null,
      children = null;
  const TrayEntry.submenu(this.label, List<TrayEntry> this.children)
    : onClick = null,
      checked = null;

  final String? label;
  final void Function()? onClick;
  final bool? checked;
  final List<TrayEntry>? children;
}

/// The notification-area icon. Left click toggles the window, right click
/// opens the menu. Knows nothing about the player.
class TrayService with TrayListener {
  TrayService({required this.onLeftClick, this.beforeMenu});

  final void Function() onLeftClick;

  /// Runs before the menu opens, to bring it up to date (screens can be
  /// plugged in at any time).
  final Future<void> Function()? beforeMenu;

  /// Tray calls that fail on some desktops (Linux trays without full
  /// AppIndicator support) must not take the app down; logged in debug
  /// builds so a real bug elsewhere still shows.
  Future<void> _guard(String what, Future<void> Function() call) async {
    try {
      await call();
    } catch (e) {
      if (kDebugMode) debugPrint('[tray] $what failed: $e');
    }
  }

  Future<void> init() async {
    // Before the icon on Windows, which keeps the first name it's given:
    // tray_manager 0.5.3 adds an icon without one under leftover memory.
    if (Platform.isWindows) await _setName();
    // Windows wants an .ico; the macOS menu bar and Linux trays a PNG.
    await _guard(
      'setIcon',
      () => trayManager.setIcon(
        Platform.isWindows ? 'assets/app_icon.ico' : 'assets/tray_icon.png',
      ),
    );
    if (Platform.isMacOS) await _setName();
    trayManager.addListener(this);
  }

  /// The tooltip. Linux AppIndicator trays have none.
  Future<void> _setName() =>
      _guard('setToolTip', () => trayManager.setToolTip('Tilawa'));

  Future<void> setMenu(List<TrayEntry> entries) => _guard(
    'setContextMenu',
    () => trayManager.setContextMenu(_menu(entries)),
  );

  Menu _menu(List<TrayEntry> entries) => Menu(
    items: [
      for (final e in entries)
        if (e.label == null)
          MenuItem.separator()
        else if (e.children case final children?)
          MenuItem.submenu(label: e.label, submenu: _menu(children))
        else if (e.checked != null)
          MenuItem.checkbox(
            label: e.label,
            checked: e.checked,
            onClick: (_) => e.onClick?.call(),
          )
        else
          MenuItem(
            label: e.label,
            disabled: e.onClick == null,
            onClick: (_) => e.onClick?.call(),
          ),
    ],
  );

  Future<void> destroy() async {
    trayManager.removeListener(this);
    await _guard('destroy', trayManager.destroy);
  }

  /// A click on a menu-bar item opens its menu on macOS (Control-click
  /// arrives here too); elsewhere the left click shows or hides Tilawa.
  @override
  void onTrayIconMouseDown() => Platform.isMacOS ? _openMenu() : onLeftClick();

  @override
  void onTrayIconRightMouseDown() => _openMenu();

  Future<void> _openMenu() async {
    await beforeMenu?.call();
    // Windows only closes a tray menu on a click elsewhere if the app's
    // window is in the foreground when it opens (TrackPopupMenu's docs);
    // tray_manager does that only when asked. A window hidden in the tray
    // stays hidden.
    await _guard(
      'popUpContextMenu',
      () => trayManager.popUpContextMenu(
        // ignore: deprecated_member_use
        bringAppToFront: Platform.isWindows,
      ),
    );
  }
}
