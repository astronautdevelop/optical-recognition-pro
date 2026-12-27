//
//  Generated file. Do not edit.
//

// clang-format off

#include "generated_plugin_registrant.h"

#include <desktop_drop/desktop_drop_plugin.h>
#include <desktop_updater/desktop_updater_plugin.h>
#include <pp_ocr/paddle_ocr_plugin.h>

void fl_register_plugins(FlPluginRegistry* registry) {
  g_autoptr(FlPluginRegistrar) desktop_drop_registrar =
      fl_plugin_registry_get_registrar_for_plugin(registry, "DesktopDropPlugin");
  desktop_drop_plugin_register_with_registrar(desktop_drop_registrar);
  g_autoptr(FlPluginRegistrar) desktop_updater_registrar =
      fl_plugin_registry_get_registrar_for_plugin(registry, "DesktopUpdaterPlugin");
  desktop_updater_plugin_register_with_registrar(desktop_updater_registrar);
  g_autoptr(FlPluginRegistrar) pp_ocr_registrar =
      fl_plugin_registry_get_registrar_for_plugin(registry, "PaddleOcrPlugin");
  paddle_ocr_plugin_register_with_registrar(pp_ocr_registrar);
}
