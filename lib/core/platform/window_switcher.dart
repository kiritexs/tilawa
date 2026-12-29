import 'package:win32/win32.dart';

/// Windows only. Puts the window [hwnd] in Alt+Tab, or takes it out.
/// window_manager's setSkipTaskbar only takes the taskbar button away.
void setInWindowSwitcher(int hwnd, {required bool shown}) {
  final style = GetWindowLongPtr(hwnd, GWL_EXSTYLE);
  SetWindowLongPtr(
    hwnd,
    GWL_EXSTYLE,
    shown ? style & ~WS_EX_TOOLWINDOW : style | WS_EX_TOOLWINDOW,
  );
}

/// Windows only. Shows the window [hwnd]; the app the user is in keeps the
/// keyboard.
void showWithoutFocus(int hwnd) => ShowWindow(hwnd, SW_SHOWNA);
