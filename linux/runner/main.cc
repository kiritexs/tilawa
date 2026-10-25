#include "my_application.h"

#include <cstdlib>
#include <cstring>

int main(int argc, char** argv) {
  // Floating lyrics placement, keep-above (always on top) and global
  // shortcuts need X11: Wayland doesn't let a client position its own
  // windows or grab keys. Where an X server or XWayland exists (DISPLAY is
  // set), use GTK's X11 backend, falling back to Wayland if that X display
  // doesn't answer. A GDK_BACKEND the user set wins (the last argument 0:
  // don't overwrite), e.g. GDK_BACKEND=wayland for sharper text on
  // fractional scaling, at the cost of those features.
  const char* display = getenv("DISPLAY");
  if (display != nullptr && strlen(display) > 0) {
    setenv("GDK_BACKEND", "x11,wayland", 0);
  }

  g_autoptr(MyApplication) app = my_application_new();
  return g_application_run(G_APPLICATION(app), argc, argv);
}
