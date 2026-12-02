/**
 * Track B 系统级虚拟屏适配器接口
 * ----------------------------------------------------------------------------
 * 目的：把"系统级虚拟屏 API"与"案例工程主流程"解耦。
 *
 *   - 默认实现（NullSystemVScreenAdapter）：返回不可用 → 主流程跑 Track A。
 *   - 真实实现（见 VirtualScreenAdapter.ets.template）：取得 ACL 权限、
 *     且 compileSdkVersion ≥ 16 后，注入进来即可启用 createVirtualScreen。
 *
 * 这样工程在任意 SDK 基线都能编译运行，同时完整呈现双轨方案。
 */

export interface SystemVScreenHandle {
  screenId: number;
  appeared: boolean;   // 可观测验证：是否在显示列表中真实出现
}

export interface ISystemVScreenAdapter {
  /** 能力是否具备（SDK 版本 + 权限） */
  isAvailable(): boolean;
  /** 创建虚拟屏并绑定 surface */
  create(name: string, width: number, height: number, density: number, surfaceId: string): Promise<SystemVScreenHandle>;
  /** 销毁虚拟屏 */
  destroy(screenId: number): void;
}

/** 默认的空适配器：永远不可用，主流程据此降级 Track A */
export class NullSystemVScreenAdapter implements ISystemVScreenAdapter {
  isAvailable(): boolean {
    return false;
  }
  async create(name: string, width: number, height: number, density: number, surfaceId: string): Promise<SystemVScreenHandle> {
    return { screenId: -1, appeared: false };
  }
  destroy(screenId: number): void {
    // no-op
  }
}
