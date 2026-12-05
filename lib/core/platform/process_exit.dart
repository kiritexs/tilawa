import 'dart:ffi';

/// Ends the process at once through the C library's `_exit`: no atexit
/// handlers, no C++ static destructors, and no GTK window teardown.
///
/// Used by Quit on Linux, once everything worth keeping is saved. Closing
/// the window there makes GTK dispose Flutter's view, and Flutter 3.50
/// can dispose its renderer while the raster thread still holds the
/// renderer's mutex: glib then aborts in `g_mutex_clear`
/// (flutter/flutter#196679; 3 times in one update test run on CachyOS,
/// 2026-12-05).
/// Drop this once a Flutter release has the fix.
void exitNow(int code) {
  final exit = DynamicLibrary.process()
      .lookupFunction<Void Function(Int32), void Function(int)>('_exit');
  exit(code);
}
