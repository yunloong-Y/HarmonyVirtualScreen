import { display } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';

/**
 * 虚拟屏管理器（Track B 核心）
 * 封装官方 @ohos.display 虚拟屏 API：create / bind / makeUnique / destroy + 可观测验证。
 * 需要 ACL 权限：ohos.permission.ACCESS_VIRTUAL_SCREEN
 */

export interface VirtualScreenOptions {
  name: string;
  width: number;      // px，例如 1920（车机横屏）
  height: number;     // px，例如 720
  density: number;    // 例如 2.0
  surfaceId: string;  // 来自 XComponent 的 surfaceId
  supportsFocus?: boolean; // API 22+
}

export interface ProbeResult {
  appeared: boolean;
  width: number;
  height: number;
  rotation: number;
}

export class VirtualScreenManager {
  private screenId: number = -1;
  private static readonly TAG = 'VirtualScreenManager';

  /** 创建虚拟屏，返回 screenId；该 id 用作 AVScreenCapture 的 displayId */
  async create(opt: VirtualScreenOptions): Promise<number> {
    const config: display.VirtualScreenConfig = {
      name: opt.name,
      width: opt.width,
      height: opt.height,
      density: opt.density,
      surfaceId: opt.surfaceId,
      supportsFocus: opt.supportsFocus ?? true,
    };
    try {
      this.screenId = await display.createVirtualScreen(config);
      console.info(`${VirtualScreenManager.TAG}: created screenId=${this.screenId}`);
      return this.screenId;
    } catch (err) {
      const e = err as BusinessError;
      console.error(`${VirtualScreenManager.TAG}: create failed code=${e.code} msg=${e.message}`);
      throw err;
    }
  }

  /** 绑定/更换虚拟屏显示的 surface */
  async bindSurface(surfaceId: string): Promise<void> {
    if (this.screenId < 0) return;
    await display.setVirtualScreenSurface(this.screenId, surfaceId);
  }

  /** 设为异源模式（ALONE），减少与主屏联动 */
  async makeUnique(): Promise<void> {
    if (this.screenId < 0) return;
    await display.makeUnique(this.screenId);
  }

  /** 销毁虚拟屏：务必在会话结束时调用，避免残留 */
  async destroy(): Promise<void> {
    if (this.screenId >= 0) {
      await display.destroyVirtualScreen(this.screenId);
      console.info(`${VirtualScreenManager.TAG}: destroyed screenId=${this.screenId}`);
      this.screenId = -1;
    }
  }

  getScreenId(): number {
    return this.screenId;
  }

  /**
   * 可观测验证：不要只信 API 返回值。
   * 创建成功不等于应用可见 —— 见 scrcpy-harmony doc/harmony.md 的教训。
   */
  probe(): ProbeResult {
    const empty: ProbeResult = { appeared: false, width: 0, height: 0, rotation: -1 };
    if (this.screenId < 0) return empty;
    try {
      const all = display.getAllDisplaysSync();
      const d = all.find((item: display.Display) => item.id === this.screenId);
      if (!d) return empty;
      return { appeared: true, width: d.width, height: d.height, rotation: d.rotation };
    } catch (err) {
      console.error(`${VirtualScreenManager.TAG}: probe failed ${JSON.stringify(err)}`);
      return empty;
    }
  }
}
