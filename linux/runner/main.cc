#include "my_application.h"

#include <cstdlib>
#include <cstring>

int main(int argc, char** argv) {
  // Tilawa's floating lyrics, window repositioning, keep-above (always-on-top pin),
  // and global shortcuts require X11 / XWayland. Wayland's xdg_shell
  // protocol explicitly forbids client-driven window positioning and keep-above.
  // When an X11 server or XWayland is available (DISPLAY is set), use the X11 backend.
  const char* display = getenv("DISPLAY");
  if (display != nullptr && strlen(display) > 0) {
    setenv("GDK_BACKEND", "x11", 1);
  }

  g_autoptr(MyApplication) app = my_application_new();
  return g_application_run(G_APPLICATION(app), argc, argv);
}
