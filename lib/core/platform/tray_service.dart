import 'dart:io';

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

  Future<void> init() async {
    // Windows wants an .ico; the macOS menu bar and Linux trays a PNG.
    try {
      await trayManager.setIcon(
        Platform.isWindows ? 'assets/app_icon.ico' : 'assets/tray_icon.png',
      );
    } catch (_) {}
    trayManager.addListener(this);
  }

  Future<void> setTooltip(String text) async {
    // Windows caps tray tooltips at 127 characters.
    // trayManager.setToolTip is not implemented on Linux (libappindicator).
    try {
      await trayManager.setToolTip(
        text.length > 120 ? text.substring(0, 120) : text,
      );
    } catch (_) {}
  }

  Future<void> setMenu(List<TrayEntry> entries) async {
    try {
      await trayManager.setContextMenu(_menu(entries));
    } catch (_) {}
  }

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
    try {
      await trayManager.destroy();
    } catch (_) {}
  }

  @override
  void onTrayIconMouseDown() => onLeftClick();

  @override
  void onTrayIconRightMouseDown() async {
    await beforeMenu?.call();
    try {
      await trayManager.popUpContextMenu();
    } catch (_) {}
  }
}
