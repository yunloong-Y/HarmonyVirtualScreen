/**
 * 输入回传协议与坐标映射（Track A / Track B 共用）
 * 车机端采集 touch/key/knob → 回传 → 主设备映射坐标 → 注入/业务处理
 */

export type InputAction = 'down' | 'move' | 'up' | 'click' | 'scroll';
export type InputType = 'touch' | 'key' | 'knob';

export interface InputEvent {
  session: string;        // 会话 token
  targetDisplayId: number;
  type: InputType;
  action: InputAction;
  x: number;              // 车机屏坐标
  y: number;
  keyCode?: number;
  timestamp: number;      // 单调时钟
}

export interface Point {
  x: number;
  y: number;
}

/**
 * 坐标映射：车机屏 → 虚拟屏（按分辨率缩放 + 旋转）
 * rotation: 0=0°, 1=90°, 2=180°, 3=270°（顺时针）
 */
export function mapCoordinate(
  e: InputEvent,
  carW: number, carH: number,
  vsW: number, vsH: number,
  rotation: number = 0
): Point {
  let x = e.x * vsW / carW;
  let y = e.y * vsH / carH;
  switch (rotation) {
    case 1: { const t = x; x = vsW - y; y = t; break; }
    case 2: x = vsW - x; y = vsH - y; break;
    case 3: { const t = x; x = y; y = vsH - t; break; }
    default: break;
  }
  return { x, y };
}

/**
 * 输入注入器接口：Track A 与 Track B 的可插拔边界
 * - Track A: BusinessProtocolInjector —— 只把事件交给自己的业务逻辑
 * - Track B: UinputInjector —— 经 native(uinput/UHID) 注入到指定 display（需 root/系统签名）
 */
export interface IInputInjector {
  inject(event: InputEvent, mapped: Point): void;
  release(): void; // 会话结束时释放所有按下的键
}

export class BusinessProtocolInjector implements IInputInjector {
  inject(event: InputEvent, mapped: Point): void {
    // Track A：映射到自有业务的 UI 事件，不触碰系统
    console.info(`BusinessInjector ${event.action} @ ${mapped.x},${mapped.y}`);
  }
  release(): void { /* no-op */ }
}
