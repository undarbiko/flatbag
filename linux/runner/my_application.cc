#include "my_application.h"

#include <cairo.h>
#include <flutter_linux/flutter_linux.h>
#ifdef GDK_WINDOWING_X11
#include <gdk/gdkx.h>
#endif
#include <math.h>

#include "flutter/generated_plugin_registrant.h"

struct _MyApplication {
  GtkApplication parent_instance;
  char** dart_entrypoint_arguments;
  GtkWindow* main_window;
  FlView* fl_view;
  FlMethodChannel* window_shape_channel;
  GtkCssProvider* shape_css_provider;
  GtkCssProvider* corner_css_provider;
};

G_DEFINE_TYPE(MyApplication, my_application, GTK_TYPE_APPLICATION)

// Handles Dart requests to query compositor transparency and update the native
// GTK visual & input shape masks (e.g. for click-through BeOS tab cutouts).
static void window_shape_method_call_cb(FlMethodChannel* channel,
                                        FlMethodCall* method_call,
                                        gpointer user_data) {
  MyApplication* self = MY_APPLICATION(user_data);
  const gchar* method = fl_method_call_get_name(method_call);
  g_autoptr(FlMethodResponse) response = nullptr;

  if (g_strcmp0(method, "isComposited") == 0) {
    gboolean composited = FALSE;
    if (self->main_window != nullptr) {
      GdkScreen* screen = gtk_widget_get_screen(GTK_WIDGET(self->main_window));
      composited = screen != nullptr && gdk_screen_is_composited(screen);
    }
    g_autoptr(FlValue) result = fl_value_new_bool(composited);
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(result));
  } else if (g_strcmp0(method, "setShapeRects") == 0) {
    if (self->main_window != nullptr) {
      GtkWidget* win_widget = GTK_WIDGET(self->main_window);
      GdkWindow* gdk_window = gtk_widget_get_window(win_widget);
      GtkStyleContext* win_ctx = gtk_widget_get_style_context(win_widget);
      if (gdk_window != nullptr) {
        FlValue* args = fl_method_call_get_args(method_call);
        FlValue* rects_val =
            (args != nullptr && fl_value_get_type(args) == FL_VALUE_TYPE_MAP)
                ? fl_value_lookup_string(args, "rects")
                : nullptr;
        if (rects_val == nullptr ||
            fl_value_get_type(rects_val) != FL_VALUE_TYPE_LIST ||
            fl_value_get_length(rects_val) == 0) {
          gdk_window_shape_combine_region(gdk_window, nullptr, 0, 0);
          gdk_window_input_shape_combine_region(gdk_window, nullptr, 0, 0);
          if (win_ctx != nullptr) {
            gtk_style_context_remove_class(win_ctx, "flatbag-shaped");
          }
        } else {
          auto read_num = [](FlValue* v) -> double {
            if (v == nullptr) return 0.0;
            if (fl_value_get_type(v) == FL_VALUE_TYPE_FLOAT) {
              return fl_value_get_float(v);
            }
            if (fl_value_get_type(v) == FL_VALUE_TYPE_INT) {
              return static_cast<double>(fl_value_get_int(v));
            }
            return 0.0;
          };

          // Translate Dart FlView coordinates into GtkWindow GdkWindow
          // coordinates so CSD shadow margins and fractional display scaling
          // never shift or clip interactive regions (e.g. vertical scrollbars).
          gint view_offset_x = 0;
          gint view_offset_y = 0;
          double scale_x = 1.0;
          double scale_y = 1.0;
          if (self->fl_view != nullptr) {
            GtkWidget* view_widget = GTK_WIDGET(self->fl_view);
            gtk_widget_translate_coordinates(view_widget, win_widget, 0, 0,
                                             &view_offset_x, &view_offset_y);
            GtkAllocation view_alloc;
            gtk_widget_get_allocation(view_widget, &view_alloc);
            const double src_w =
                read_num(fl_value_lookup_string(args, "sourceWidth"));
            const double src_h =
                read_num(fl_value_lookup_string(args, "sourceHeight"));
            if (src_w > 1.0 && view_alloc.width > 1) {
              scale_x = static_cast<double>(view_alloc.width) / src_w;
            }
            if (src_h > 1.0 && view_alloc.height > 1) {
              scale_y = static_cast<double>(view_alloc.height) / src_h;
            }
          }

          cairo_region_t* region = cairo_region_create();
          const size_t count = fl_value_get_length(rects_val);
          for (size_t i = 0; i < count; i++) {
            FlValue* item = fl_value_get_list_value(rects_val, i);
            if (item == nullptr ||
                fl_value_get_type(item) != FL_VALUE_TYPE_MAP) {
              continue;
            }
            FlValue* xv = fl_value_lookup_string(item, "x");
            FlValue* yv = fl_value_lookup_string(item, "y");
            FlValue* wv = fl_value_lookup_string(item, "w");
            FlValue* hv = fl_value_lookup_string(item, "h");
            if (xv == nullptr || yv == nullptr || wv == nullptr ||
                hv == nullptr) {
              continue;
            }
            const double x0 = view_offset_x + read_num(xv) * scale_x;
            const double y0 = view_offset_y + read_num(yv) * scale_y;
            const double x1 = x0 + read_num(wv) * scale_x;
            const double y1 = y0 + read_num(hv) * scale_y;
            cairo_rectangle_int_t rect;
            rect.x = static_cast<int>(floor(x0));
            rect.y = static_cast<int>(floor(y0));
            rect.width = static_cast<int>(ceil(x1)) - rect.x;
            rect.height = static_cast<int>(ceil(y1)) - rect.y;
            if (rect.width > 0 && rect.height > 0) {
              cairo_region_union_rectangle(region, &rect);
            }
          }
          if (win_ctx != nullptr) {
            gtk_style_context_add_class(win_ctx, "flatbag-shaped");
          }
          gdk_window_shape_combine_region(gdk_window, region, 0, 0);
          gdk_window_input_shape_combine_region(gdk_window, region, 0, 0);
          cairo_region_destroy(region);
        }
      }
    }
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(nullptr));
  } else if (g_strcmp0(method, "setCornerRadius") == 0) {
    if (self->main_window != nullptr && self->corner_css_provider != nullptr) {
      GtkWidget* win_widget = GTK_WIDGET(self->main_window);
      GtkStyleContext* win_ctx = gtk_widget_get_style_context(win_widget);
      FlValue* args = fl_method_call_get_args(method_call);
      FlValue* rv =
          (args != nullptr && fl_value_get_type(args) == FL_VALUE_TYPE_MAP)
              ? fl_value_lookup_string(args, "radius")
              : nullptr;
      double radius = 0.0;
      if (rv != nullptr) {
        if (fl_value_get_type(rv) == FL_VALUE_TYPE_FLOAT) {
          radius = fl_value_get_float(rv);
        } else if (fl_value_get_type(rv) == FL_VALUE_TYPE_INT) {
          radius = static_cast<double>(fl_value_get_int(rv));
        }
      }
      if (radius < 0.0) radius = 0.0;
      if (radius > 40.0) radius = 40.0;

      if (radius <= 0.1) {
        if (win_ctx != nullptr) {
          gtk_style_context_remove_class(win_ctx, "flatbag-rounded");
        }
      } else {
        gchar radius_buf[G_ASCII_DTOSTR_BUF_SIZE];
        g_ascii_formatd(radius_buf, sizeof(radius_buf), "%.1f", radius);
        g_autofree gchar* css = g_strdup_printf(
            "window.flatbag-rounded, window.flatbag-rounded decoration {"
            "  border-radius: %spx;"
            "  background-color: transparent;"
            "}",
            radius_buf);
        gtk_css_provider_load_from_data(self->corner_css_provider, css, -1,
                                        nullptr);
        if (win_ctx != nullptr) {
          gtk_style_context_add_class(win_ctx, "flatbag-rounded");
        }
      }
    }
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(nullptr));
  } else {
    response = FL_METHOD_RESPONSE(fl_method_not_implemented_response_new());
  }

  fl_method_call_respond(method_call, response, nullptr);
}

// Called when first Flutter frame received.
static void first_frame_cb(MyApplication* self, FlView* view) {
  gtk_widget_show(gtk_widget_get_toplevel(GTK_WIDGET(view)));
}

// Implements GApplication::activate.
static void my_application_activate(GApplication* application) {
  MyApplication* self = MY_APPLICATION(application);
  GtkWindow* window =
      GTK_WINDOW(gtk_application_window_new(GTK_APPLICATION(application)));
  self->main_window = window;

  // Enable RGBA visual when a compositor is active so non-rectangular window
  // shapes (such as BeOS tab cutouts and rounded window corners) render
  // transparently rather than opaque black.
  GdkScreen* rgba_screen = gtk_widget_get_screen(GTK_WIDGET(window));
  gboolean is_composited =
      rgba_screen != nullptr && gdk_screen_is_composited(rgba_screen);
  if (is_composited) {
    GdkVisual* rgba_visual = gdk_screen_get_rgba_visual(rgba_screen);
    if (rgba_visual != nullptr) {
      gtk_widget_set_visual(GTK_WIDGET(window), rgba_visual);
      gtk_widget_set_app_paintable(GTK_WIDGET(window), TRUE);
    }
    self->shape_css_provider = gtk_css_provider_new();
    gtk_css_provider_load_from_data(
        self->shape_css_provider,
        "window.flatbag-shaped, window.flatbag-shaped decoration {"
        "  background-color: transparent;"
        "  border: none;"
        "  box-shadow: none;"
        "  outline: none;"
        "  border-radius: 0;"
        "}",
        -1, nullptr);
    gtk_style_context_add_provider_for_screen(
        rgba_screen, GTK_STYLE_PROVIDER(self->shape_css_provider),
        GTK_STYLE_PROVIDER_PRIORITY_USER);
    self->corner_css_provider = gtk_css_provider_new();
    gtk_style_context_add_provider_for_screen(
        rgba_screen, GTK_STYLE_PROVIDER(self->corner_css_provider),
        GTK_STYLE_PROVIDER_PRIORITY_USER);
  }

  // Use a header bar when running in GNOME as this is the common style used
  // by applications and is the setup most users will be using (e.g. Ubuntu
  // desktop).
  // If running on X and not using GNOME then just use a traditional title bar
  // in case the window manager does more exotic layout, e.g. tiling.
  // If running on Wayland assume the header bar will work (may need changing
  // if future cases occur).
  gboolean use_header_bar = TRUE;
#ifdef GDK_WINDOWING_X11
  GdkScreen* screen = gtk_window_get_screen(window);
  if (GDK_IS_X11_SCREEN(screen)) {
    const gchar* wm_name = gdk_x11_screen_get_window_manager_name(screen);
    if (g_strcmp0(wm_name, "GNOME Shell") != 0) {
      use_header_bar = FALSE;
    }
  }
#endif
  if (use_header_bar) {
    GtkHeaderBar* header_bar = GTK_HEADER_BAR(gtk_header_bar_new());
    gtk_widget_show(GTK_WIDGET(header_bar));
    gtk_header_bar_set_title(header_bar, "FlatBag");
    gtk_header_bar_set_show_close_button(header_bar, TRUE);
    gtk_window_set_titlebar(window, GTK_WIDGET(header_bar));
  } else {
    gtk_window_set_title(window, "FlatBag");
  }

  gtk_window_set_default_size(window, 1280, 720);

  g_autoptr(FlDartProject) project = fl_dart_project_new();
  fl_dart_project_set_dart_entrypoint_arguments(
      project, self->dart_entrypoint_arguments);

  FlView* view = fl_view_new(project);
  self->fl_view = view;
  GdkRGBA background_color;
  // Use transparent backing when composited to support shaped windows (BeOS tab,
  // rounded outer corners), falling back to opaque black on uncomposited X11.
  gdk_rgba_parse(&background_color, is_composited ? "#00000000" : "#000000");
  fl_view_set_background_color(view, &background_color);
  gtk_widget_show(GTK_WIDGET(view));
  gtk_container_add(GTK_CONTAINER(window), GTK_WIDGET(view));

  // Show the window when Flutter renders.
  // Requires the view to be realized so we can start rendering.
  g_signal_connect_swapped(view, "first-frame", G_CALLBACK(first_frame_cb),
                           self);
  gtk_widget_realize(GTK_WIDGET(view));

  fl_register_plugins(FL_PLUGIN_REGISTRY(view));

  FlEngine* engine = fl_view_get_engine(view);
  g_autoptr(FlStandardMethodCodec) shape_codec =
      fl_standard_method_codec_new();
  self->window_shape_channel = fl_method_channel_new(
      fl_engine_get_binary_messenger(engine),
      "io.github.undarbiko.flatbag/window_shape",
      FL_METHOD_CODEC(shape_codec));
  fl_method_channel_set_method_call_handler(
      self->window_shape_channel, window_shape_method_call_cb, self, nullptr);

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
  g_clear_object(&self->window_shape_channel);
  g_clear_object(&self->shape_css_provider);
  g_clear_object(&self->corner_css_provider);
  self->fl_view = nullptr;
  self->main_window = nullptr;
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
                                     G_APPLICATION_NON_UNIQUE, nullptr));
}
