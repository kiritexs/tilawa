#include "my_application.h"

#include <flutter_linux/flutter_linux.h>
#ifdef GDK_WINDOWING_X11
#include <gdk/gdkx.h>
#endif

#include "flutter/generated_plugin_registrant.h"

struct _MyApplication {
  GtkApplication parent_instance;
  char** dart_entrypoint_arguments;
};

G_DEFINE_TYPE(MyApplication, my_application, GTK_TYPE_APPLICATION)

// Implements GApplication::activate.
static void my_application_activate(GApplication* application) {
  MyApplication* self = MY_APPLICATION(application);

  // Single instance: a second launch activates this one, which brings the
  // existing window forward instead of opening another.
  GList* windows = gtk_application_get_windows(GTK_APPLICATION(application));
  if (windows != nullptr) {
    gtk_window_present(GTK_WINDOW(windows->data));
    return;
  }

  GtkWindow* window =
      GTK_WINDOW(gtk_application_window_new(GTK_APPLICATION(application)));

  // Tilawa draws its own custom title bar. On Wayland with KDE/KWin,
  // we must opt into Client-Side Decorations (CSD) via gtk_window_set_titlebar
  // so KWin doesn't enforce Server-Side Decorations (SSD), and then disable
  // window decorations so neither KWin nor GTK draws a title bar.
  gtk_window_set_title(window, "Tilawa");
  gtk_window_set_default_size(window, 440, 580);

  // Set the window icon so the taskbar, dock, and Alt+Tab show Tilawa's icon
  // instead of the generic X11 ('X') or Wayland ('W') fallback icon.
  g_autofree gchar* exe_path = g_file_read_link("/proc/self/exe", nullptr);
  g_autofree gchar* exe_dir =
      exe_path != nullptr ? g_path_get_dirname(exe_path) : nullptr;

  g_autofree gchar* asset_icon =
      exe_dir != nullptr ? g_build_filename(exe_dir, "data", "flutter_assets",
                                            "assets", "icon.png", nullptr)
                         : nullptr;
  g_autofree gchar* bundle_icon =
      exe_dir != nullptr ? g_build_filename(exe_dir, "tilawa.png", nullptr)
                         : nullptr;
  const gchar* dev_icon = "assets/icon.png";

  const gchar* chosen_icon = nullptr;
  if (asset_icon != nullptr && g_file_test(asset_icon, G_FILE_TEST_EXISTS)) {
    chosen_icon = asset_icon;
  } else if (bundle_icon != nullptr &&
             g_file_test(bundle_icon, G_FILE_TEST_EXISTS)) {
    chosen_icon = bundle_icon;
  } else if (g_file_test(dev_icon, G_FILE_TEST_EXISTS)) {
    chosen_icon = dev_icon;
  }

  if (chosen_icon != nullptr) {
    gtk_window_set_icon_from_file(window, chosen_icon, nullptr);
    gtk_window_set_default_icon_from_file(chosen_icon, nullptr);
  }

  GtkWidget* dummy_titlebar = gtk_box_new(GTK_ORIENTATION_HORIZONTAL, 0);
  gtk_widget_set_size_request(dummy_titlebar, 0, 0);
  gtk_window_set_titlebar(window, dummy_titlebar);
  gtk_window_set_decorated(window, FALSE);

  // An RGBA visual lets the floating lyrics be see-through where a
  // compositor is running.
  GdkScreen* screen = gtk_window_get_screen(window);
  GdkVisual* visual = gdk_screen_get_rgba_visual(screen);
  if (visual != nullptr && gdk_screen_is_composited(screen)) {
    gtk_widget_set_visual(GTK_WIDGET(window), visual);
  }
  gtk_widget_set_app_paintable(GTK_WIDGET(window), TRUE);

  g_autoptr(FlDartProject) project = fl_dart_project_new();
  fl_dart_project_set_dart_entrypoint_arguments(
      project, self->dart_entrypoint_arguments);

  FlView* view = fl_view_new(project);
  GdkRGBA background_color;
  // Transparent: the app paints its own background, and the floating
  // lyrics need to see through the window.
  gdk_rgba_parse(&background_color, "#00000000");
  fl_view_set_background_color(view, &background_color);
  gtk_widget_show(GTK_WIDGET(view));
  gtk_container_add(GTK_CONTAINER(window), GTK_WIDGET(view));

  // The window is shown from Dart (window_manager's waitUntilReadyToShow),
  // so a start at login can stay in the tray.
  gtk_widget_realize(GTK_WIDGET(window));
  gtk_widget_realize(GTK_WIDGET(view));

  fl_register_plugins(FL_PLUGIN_REGISTRY(view));

  gtk_widget_grab_focus(GTK_WIDGET(view));
}

// Implements GApplication::local_command_line.
static gboolean my_application_local_command_line(GApplication* application,
                                                  gchar*** arguments,
                                                  int* exit_status) {
  MyApplication* self = MY_APPLICATION(application);
  // Strip out the first argument as it is the binary name.
  self->dart_entrypoint_arguments = g_strdupv(*arguments + 1);

  g_autoptr(GError) error = nullptr;
  if (!g_application_register(application, nullptr, &error)) {
    g_warning("Failed to register: %s", error->message);
    *exit_status = 1;
    return TRUE;
  }

  g_application_activate(application);
  *exit_status = 0;

  return TRUE;
}

// Implements GApplication::startup.
static void my_application_startup(GApplication* application) {
  // MyApplication* self = MY_APPLICATION(object);

  // Perform any actions required at application startup.

  G_APPLICATION_CLASS(my_application_parent_class)->startup(application);
}

// Implements GApplication::shutdown.
static void my_application_shutdown(GApplication* application) {
  // MyApplication* self = MY_APPLICATION(object);

  // Perform any actions required at application shutdown.

  G_APPLICATION_CLASS(my_application_parent_class)->shutdown(application);
}

// Implements GObject::dispose.
static void my_application_dispose(GObject* object) {
  MyApplication* self = MY_APPLICATION(object);
  g_clear_pointer(&self->dart_entrypoint_arguments, g_strfreev);
  G_OBJECT_CLASS(my_application_parent_class)->dispose(object);
}

static void my_application_class_init(MyApplicationClass* klass) {
  G_APPLICATION_CLASS(klass)->activate = my_application_activate;
  G_APPLICATION_CLASS(klass)->local_command_line =
      my_application_local_command_line;
  G_APPLICATION_CLASS(klass)->startup = my_application_startup;
  G_APPLICATION_CLASS(klass)->shutdown = my_application_shutdown;
  G_OBJECT_CLASS(klass)->dispose = my_application_dispose;
}

static void my_application_init(MyApplication* self) {}

MyApplication* my_application_new() {
  // Set the program name to the application ID, which helps various systems
  // like GTK and desktop environments map this running application to its
  // corresponding .desktop file. This ensures better integration by allowing
  // the application to be recognized beyond its binary name.
  g_set_prgname(APPLICATION_ID);

  return MY_APPLICATION(g_object_new(my_application_get_type(),
                                     "application-id", APPLICATION_ID, "flags",
                                     static_cast<GApplicationFlags>(0), nullptr));
}
