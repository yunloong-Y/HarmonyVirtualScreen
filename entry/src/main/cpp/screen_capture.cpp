/*
 * AVScreenCapture 采集"指定虚拟屏"并输出 H264 码流（Track B 采集编码层骨架）
 * 参考：openharmony/docs avscreencapture-c-basic-process.md
 * 编译依赖：libnative_avscreen_capture.so libnative_buffer.so libnative_media_core.so
 *
 * 注意：本文件为架构骨架，展示关键调用链；NAPI 导出、线程模型、缓冲区生命周期
 * 需在接入真实 DevEco 工程时补齐。切勿把返回值当作"采集成功"的唯一依据，
 * 必须验证码流内容是否来自目标 displayId（画差异图案比对）。
 */

#include "napi/native_api.h"
#include <multimedia/player_framework/native_avscreen_capture.h>
#include <multimedia/player_framework/native_avscreen_capture_base.h>
#include <cstdint>

namespace hvs {

OH_AVScreenCapture* g_capture = nullptr;
int32_t g_targetDisplayId = 0;

// 码流回调：每帧 H264 数据 + 单调时钟时间戳
void OnBufferAvailable(OH_AVScreenCapture* capture,
                       OH_AVBuffer* buffer,
                       OH_AVScreenCaptureBufferType type,
                       int64_t timestamp,
                       void* userData) {
  (void)capture; (void)userData;
  if (type != OH_SCREEN_CAPTURE_BUFFERTYPE_VIDEO) return;

  uint8_t* data = OH_AVBuffer_GetAddr(buffer);
  if (data == nullptr) return;

  // TODO: 读取 OH_AVCodecBufferAttr 获取关键帧标志/尺寸
  // TODO: 组装 {session token, timestamp, flags, payload} 投递到 StreamSender
  (void)data; (void)timestamp;
}

void OnStateChange(OH_AVScreenCapture* capture,
                   OH_AVScreenCaptureStateCode stateCode,
                   void* userData) {
  (void)capture; (void)userData;
  // TODO: 处理 CANCELED / STARTED / STOPPED，通知 ArkTS 层
  (void)stateCode;
}

void OnError(OH_AVScreenCapture* capture, int32_t errorCode, void* userData) {
  (void)capture; (void)userData;
  // TODO: 上报错误码，触发降级（回退 Track A 或主屏采集）
  (void)errorCode;
}

extern "C" void ConfigureAndStart(int32_t displayId, int width, int height, int bitrate, int fps) {
  g_targetDisplayId = displayId;
  g_capture = OH_AVScreenCapture_Create();

  // 关键：captureMode = SPECIFIED_SCREEN，从 createVirtualScreen 返回的 id 采集
  OH_VideoCaptureInfo videoCapInfo = {
      .videoFrameWidth = width,
      .videoFrameHeight = height,
      .videoSource = OH_VIDEO_SOURCE_SURFACE_RGBA,
      .displayId = displayId,
  };
  OH_VideoEncInfo videoEncInfo = {
      .videoCodec = OH_H264,
      .videoBitrate = bitrate,
      .videoFrameRate = fps,
  };
  OH_VideoInfo videoInfo = {
      .videoCapInfo = videoCapInfo,
      .videoEncInfo = videoEncInfo,
  };
  OH_AVScreenCaptureConfig config = {
      .dataType = OH_ORIGINAL_STREAM,
      .captureMode = OH_CAPTURE_SPECIFIED_SCREEN,
      .videoInfo = videoInfo,
  };

  OH_AVScreenCapture_Init(g_capture, config);
  OH_AVScreenCapture_SetErrorCallback(g_capture, OnError, nullptr);
  OH_AVScreenCapture_SetStateCallback(g_capture, OnStateChange, nullptr);
  OH_AVScreenCapture_SetDataCallback(g_capture, OnBufferAvailable, nullptr);
  OH_AVScreenCapture_StartScreenCapture(g_capture);
}

extern "C" void Stop() {
  if (g_capture != nullptr) {
    OH_AVScreenCapture_StopScreenCapture(g_capture);
    OH_AVScreenCapture_Release(g_capture);
    g_capture = nullptr;
  }
}

}  // namespace hvs

/* NAPI 导出示例（骨架）：
 * extern "C" napi_value StartCapture(napi_env env, napi_callback_info info) { ... }
 * extern "C" napi_value StopCapture(napi_env env, napi_callback_info info) { ... }
 */
