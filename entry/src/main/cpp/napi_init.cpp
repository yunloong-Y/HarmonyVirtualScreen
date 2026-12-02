#include "napi/native_api.h"
#include <cstdint>

extern "C" void ConfigureAndStart(int32_t displayId, int width, int height, int bitrate, int fps);
extern "C" void Stop();

static napi_value StartCapture(napi_env env, napi_callback_info info) {
  size_t argc = 5;
  napi_value args[5] = {nullptr};
  napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);

  int32_t displayId = 0, width = 1920, height = 720, bitrate = 4000000, fps = 30;
  if (argc >= 1) napi_get_value_int32(env, args[0], &displayId);
  if (argc >= 2) napi_get_value_int32(env, args[1], &width);
  if (argc >= 3) napi_get_value_int32(env, args[2], &height);
  if (argc >= 4) napi_get_value_int32(env, args[3], &bitrate);
  if (argc >= 5) napi_get_value_int32(env, args[4], &fps);

  ConfigureAndStart(displayId, width, height, bitrate, fps);
  return nullptr;
}

static napi_value StopCapture(napi_env env, napi_callback_info info) {
  Stop();
  return nullptr;
}

EXTERN_C_START
static napi_value Init(napi_env env, napi_value exports) {
  napi_property_descriptor desc[] = {
      {"startCapture", nullptr, StartCapture, nullptr, nullptr, nullptr, napi_default, nullptr},
      {"stopCapture", nullptr, StopCapture, nullptr, nullptr, nullptr, napi_default, nullptr},
  };
  napi_define_properties(env, exports, sizeof(desc) / sizeof(desc[0]), desc);
  return exports;
}
EXTERN_C_END

static napi_module hvsModule = {
    .nm_version = 1,
    .nm_flags = 0,
    .nm_filename = nullptr,
    .nm_register_func = Init,
    .nm_modname = "hvs",
    .nm_priv = nullptr,
    .reserved = {0},
};

extern "C" __attribute__((constructor)) void RegisterHvsModule() {
  napi_module_register(&hvsModule);
}
