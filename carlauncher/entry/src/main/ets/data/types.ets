/**
 * 全局数据模型
 * HVS CarLauncher · 车机虚拟屏案例工程
 */

/** 虚拟屏运行轨道 */
export enum HvsTrack {
  APP_LEVEL = 0,   // Track A：应用级远程 UI（无需 root / ACL）
  SYSTEM_LEVEL = 1 // Track B：系统级虚拟屏（需 ACCESS_VIRTUAL_SCREEN ACL）
}

/** 虚拟屏会话状态（对应投屏 6 环链路） */
export interface VScreenSession {
  track: HvsTrack;
  active: boolean;
  screenId: number;          // createVirtualScreen 返回值；Track A 为 -1
  width: number;
  height: number;
  density: number;
  surfaceBound: boolean;     // setVirtualScreenSurface 是否成功
  captureRunning: boolean;   // AVScreenCapture 是否在采集
  inputBound: boolean;       // 输入回传是否打通
  latencyMs: number;         // 端到端延迟（演示值）
  bitrateKbps: number;       // 视频码率（演示值）
  startedAt: number;
}

/** 音乐曲目 */
export interface Track {
  title: string;
  artist: string;
  album: string;
  durationSec: number;
  coverColor: string;    // 用纯色模拟封面，避免依赖图片资源
  coverGlyph: string;
}

/** 导航信息 */
export interface NavInfo {
  destination: string;
  remainKm: number;
  remainMin: number;
  eta: string;
  nextRoad: string;
  nextDistanceM: number;
  traffic: 'smooth' | 'slow' | 'jam';
  laneHint: number[];     // 可行驶车道编号
  decodedFrame: boolean;  // 导航画面是否来自解码流（体现"导航解码"）
  codec: string;          // H264 / H265
  fps: number;
}

/** ADAS 驾驶辅助信息 */
export interface AdasInfo {
  speedKmh: number;
  speedLimit: number;
  followingDistanceM: number;
  laneDeparture: boolean;
  blindSpotLeft: boolean;
  blindSpotRight: boolean;
  collisionWarning: boolean;
  driverMonitor: 'focused' | 'drowsy' | 'distracted';
}

/** 天气信息 */
export interface WeatherInfo {
  city: string;
  temperature: number;
  condition: string;
  glyph: string;
  highTemp: number;
  lowTemp: number;
  humidity: number;
  aqi: number;
  wind: string;
  forecast: DayForecast[];
}

export interface DayForecast {
  day: string;
  glyph: string;
  high: number;
  low: number;
}

/** Dock 应用项 */
export interface DockApp {
  id: string;
  label: string;
  glyph: string;
  color: string;
}

/** 负一屏卡片 */
export interface NegativeCard {
  id: string;
  title: string;
  subtitle: string;
  glyph: string;
  color: string;
}

export function defaultVScreenSession(): VScreenSession {
  return {
    track: HvsTrack.APP_LEVEL,
    active: false,
    screenId: -1,
    width: 1920,
    height: 720,
    density: 2.0,
    surfaceBound: false,
    captureRunning: false,
    inputBound: false,
    latencyMs: 0,
    bitrateKbps: 0,
    startedAt: 0
  };
}
