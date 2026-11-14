#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <shobjidl.h>
#include <windows.h>

#include "flutter_window.h"
#include "utils.h"

namespace {

// Windows names a desktop app in the media flyout (and groups it on the
// taskbar) by its AppUserModelID, resolved through a Start-menu shortcut
// with the same ID: the installer creates one (installer/tilawa.iss).
// Without it, the flyout says "Unknown app"; a copy run straight from the
// build folder has no shortcut, so it stays unnamed there.
constexpr wchar_t kAppUserModelId[] = L"Kiritex.Tilawa";

}  // namespace

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // Single instance: a tray app launched twice would add a second tray
  // icon and fight over the global hotkeys. Surface the running one.
  ::CreateMutexW(nullptr, TRUE, L"Kiritex.Tilawa.SingleInstance");
  if (::GetLastError() == ERROR_ALREADY_EXISTS) {
    HWND existing = ::FindWindowW(L"FLUTTER_RUNNER_WIN32_WINDOW", L"Tilawa");
    if (existing) {
      ::ShowWindow(existing, SW_SHOW);
      ::ShowWindow(existing, SW_RESTORE);
      ::SetForegroundWindow(existing);
    }
    return EXIT_SUCCESS;
  }

  // Before any window exists, so the taskbar groups it under this ID too.
  ::SetCurrentProcessExplicitAppUserModelID(kAppUserModelId);

  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");

  // Skia, not Impeller (the default since Flutter 3.47). Measured on an
  // Intel UHD 630 at 120 Hz (2026-11-14, profile build, main screen):
  // Impeller drew 23-37 frames a second with the raster thread at 83% of a
  // core; Skia drew 75 with it at 51%, less GPU and ~90 MB less memory.
  // Flutter plans to remove this fallback; see documents/roadmap.md.
  project.set_impeller_switch(flutter::ImpellerSwitch::Disabled);

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(440, 560);
  if (!window.Create(L"Tilawa", origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}
