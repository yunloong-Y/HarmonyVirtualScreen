import { Track, NavInfo, AdasInfo, WeatherInfo, DockApp, NegativeCard } from './types';

/** 演示用静态数据。真实项目由车机 CAN / 导航 SDK / 媒体服务驱动。 */

export const PLAYLIST: Track[] = [
  { title: 'Highway to Dawn', artist: 'Night Drive', album: 'Neon Miles', durationSec: 245,
    coverColor: '#3B82F6', coverGlyph: '♫' },
  { title: 'Midnight Coast', artist: 'Luna Sky', album: 'After Rain', durationSec: 198,
    coverColor: '#8B5CF6', coverGlyph: '♪' },
  { title: 'City Lights', artist: 'The Signals', album: 'Overpass', durationSec: 223,
    coverColor: '#EC4899', coverGlyph: '♬' }
];

export const DEFAULT_NAV: NavInfo = {
  destination: '杭州 · 云栖小镇',
  remainKm: 18.6,
  remainMin: 26,
  eta: '14:38',
  nextRoad: '保持左侧行驶',
  nextDistanceM: 350,
  traffic: 'smooth',
  laneHint: [2, 3],
  decodedFrame: true,
  codec: 'H264',
  fps: 30
};

export const DEFAULT_ADAS: AdasInfo = {
  speedKmh: 88,
  speedLimit: 100,
  followingDistanceM: 42,
  laneDeparture: false,
  blindSpotLeft: false,
  blindSpotRight: true,
  collisionWarning: false,
  driverMonitor: 'focused'
};

export const DEFAULT_WEATHER: WeatherInfo = {
  city: '杭州',
  temperature: 26,
  condition: '多云转晴',
  glyph: '☀',
  highTemp: 29,
  lowTemp: 19,
  humidity: 62,
  aqi: 45,
  wind: '东南风 2级',
  forecast: [
    { day: '今天', glyph: '☀', high: 29, low: 19 },
    { day: '明天', glyph: '☁', high: 27, low: 18 },
    { day: '周三', glyph: '☂', high: 24, low: 17 },
    { day: '周四', glyph: '☀', high: 30, low: 20 }
  ]
};

/**
 * 问界 M9 真实桌面 Dock（对照实拍：应用 / 设置 / Petal Maps / 音乐 / 蓝牙音乐 / 畅连 / 提醒）
 * 末尾两项为本案例工程保留：3D 车模控制台、虚拟屏方案入口。
 */
export const DOCK_APPS: DockApp[] = [
  { id: 'apps', label: '应用', glyph: '▦', color: '#3B82F6' },
  { id: 'settings', label: '设置', glyph: '⚙', color: '#6B7280' },
  { id: 'nav', label: 'Petal Maps', glyph: '◆', color: '#10B981' },
  { id: 'music', label: '音乐', glyph: '♫', color: '#4B5563' },
  { id: 'bluetooth', label: '蓝牙音乐', glyph: 'ᛒ', color: '#3B82F6' },
  { id: 'connect', label: '畅连', glyph: '◉', color: '#10B981' },
  { id: 'notice', label: '提醒', glyph: 'ⓘ', color: '#2563EB' },
  { id: 'car3d', label: '3D车模', glyph: '◈', color: '#06B6D4' },
  { id: 'vscreen', label: '虚拟屏', glyph: '▣', color: '#8B5CF6' }
];

export const NEGATIVE_CARDS: NegativeCard[] = [
  { id: 'calendar', title: '日程', subtitle: '15:00 产品评审会', glyph: '▦', color: '#3B82F6' },
  { id: 'home', title: '回家', subtitle: '预计 32 分钟到达', glyph: '⌂', color: '#10B981' },
  { id: 'charge', title: '电量', subtitle: '78% · 续航 312km', glyph: '⚡', color: '#F59E0B' },
  { id: 'message', title: '消息', subtitle: '3 条未读', glyph: '✉', color: '#8B5CF6' }
];

/** 根据时间生成简单问候语 */
export function greeting(hour: number): string {
  if (hour < 6) return '夜深了，注意安全';
  if (hour < 11) return '早上好';
  if (hour < 13) return '中午好';
  if (hour < 18) return '下午好';
  return '晚上好';
}

/** 格式化秒为 mm:ss */
export function fmtTime(sec: number): string {
  const m = Math.floor(sec / 60);
  const s = Math.floor(sec % 60);
  return `${m < 10 ? '0' : ''}${m}:${s < 10 ? '0' : ''}${s}`;
}
