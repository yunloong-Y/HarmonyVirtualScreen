cmake_minimum_required(VERSION 3.4.1)
project(HarmonyVirtualScreen)

set(CMAKE_CXX_STANDARD 17)

add_library(hvs SHARED
  screen_capture.cpp
  napi_init.cpp
)

target_include_directories(hvs PRIVATE
  ${CMAKE_CURRENT_SOURCE_DIR}
)

# AVScreenCapture 采集 + 编码所需的系统库
target_link_libraries(hvs PUBLIC
  libace_napi.z.so
  libnative_avscreen_capture.so
  libnative_buffer.so
  libnative_media_core.so
  libhilog_ndk.z.so
)
