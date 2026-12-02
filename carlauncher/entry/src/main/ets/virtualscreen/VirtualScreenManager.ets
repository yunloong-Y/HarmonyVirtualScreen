import { HvsTrack, VScreenSession, defaultVScreenSession } from '../data/types';
import { ISystemVScreenAdapter, NullSystemVScreenAdapter } from './ISystemVScreenAdapter';

/**
 * ============================================================================
 * 虚拟屏会话管理器（HVS 方案核心）
 * ============================================================================
 * 把微信文章论证的「双轨策略」工程化：
 *
 *  Track B（系统级虚拟屏）：注入真实 ISystemVScreenAdapter 后，调用
 *    display.createVirtualScreen → setVirtualScreenSurface → AVScreenCapture
 *    (SPECIFIED_SCREEN by displayId) → 传输 → 输入注入。
 *    需要 ohos.permission.ACCESS_VIRTUAL_SCREEN (ACL 白名单) + compileSdk ≥ 16。
 *
 *  Track A（应用级虚拟屏）：默认路径。无权限时在同一应用内维护一块"逻辑虚拟屏"
 *    画布，把车机 UI 渲染到这块独立区域，业务协议驱动，任何手机可运行。
 *
 *  遵循 scrcpy-harmony 的教训：API 返回成功 ≠ 实际可见，每步做可观测探测。
 * ============================================================================
 */
export class VirtualScreenManager {
  private static instance: VirtualScreenManager = new VirtualScreenManager();
  private session: VScreenSession = defaultVScreenSession();
  private adapter: ISystemVScreenAdapter = new NullSystemVScreenAdapter();
  private lastError: string = '';

  static getInstance(): VirtualScreenManager {
    return VirtualScreenManager.instance;
  }

  /** 取得 ACL 权限后，可注入真实系统虚拟屏适配器以启用 Track B */
  setSystemAdapter(adapter: ISystemVScreenAdapter): void {
    this.adapter = adapter;
  }

  /** 返回会话快照（新引用），确保 @State 赋值能触发 UI 刷新 */
  getSession(): VScreenSession {
    const s = this.session;
    return {
      track: s.track,
      active: s.active,
      screenId: s.screenId,
      width: s.width,
      height: s.height,
      density: s.density,
      surfaceBound: s.surfaceBound,
      captureRunning: s.captureRunning,
      inputBound: s.inputBound,
      latencyMs: s.latencyMs,
      bitrateKbps: s.bitrateKbps,
      startedAt: s.startedAt
    };
  }

  getLastError(): string {
    return this.lastError;
  }

  /** 当前是否具备系统级虚拟屏能力 */
  probeSystemCapability(): boolean {
    return this.adapter.isAvailable();
  }

  /**
   * 启动虚拟屏会话：优先 Track B，失败自动降级 Track A，保证任何设备能运行。
   */
  async start(width: number, height: number, density: number, surfaceId: string): Promise<VScreenSession> {
    this.lastError = '';
    const s: VScreenSession = defaultVScreenSession();
    s.width = width;
    s.height = height;
    s.density = density;
    s.startedAt = Date.now();

    // ── 尝试 Track B ──────────────────────────────────────────────
    if (this.adapter.isAvailable()) {
      try {
        const handle = await this.adapter.create('HVS_CAR_VSCREEN', width, height, density, surfaceId);
        if (handle.appeared && handle.screenId >= 0) {
          s.screenId = handle.screenId;
          s.track = HvsTrack.SYSTEM_LEVEL;
          s.surfaceBound = true;
          this.session = s;
          return this.session;
        }
        this.lastError = '适配器创建返回成功但可观测验证未通过（display 未真实注册）';
        this.adapter.destroy(handle.screenId);
      } catch (err) {
        this.lastError = `Track B 调用失败: ${(err as Error).message}`;
      }
    } else {
      this.lastError = '未注入系统虚拟屏适配器（需 ACL 权限 + compileSdk ≥ 16），使用 Track A';
    }

    // ── 降级 Track A：应用级虚拟屏 ──────────────────────────────
    s.track = HvsTrack.APP_LEVEL;
    s.screenId = -1;
    s.surfaceBound = true;
    s.active = true;
    this.session = s;
    return this.session;
  }

  /** 采集链路状态（真实项目对接 AVScreenCapture C API） */
  markCapture(on: boolean, bitrateKbps: number): void {
    this.session.captureRunning = on;
    this.session.bitrateKbps = bitrateKbps;
  }

  /** 输入回传状态（真实项目对接 uinput/UHID 或业务协议） */
  markInput(on: boolean): void {
    this.session.inputBound = on;
  }

  updateTelemetry(latencyMs: number): void {
    this.session.latencyMs = latencyMs;
  }

  /** 结束会话，释放资源 */
  async stop(): Promise<void> {
    if (this.session.track === HvsTrack.SYSTEM_LEVEL && this.session.screenId >= 0) {
      this.adapter.destroy(this.session.screenId);
    }
    this.session = defaultVScreenSession();
  }
}
