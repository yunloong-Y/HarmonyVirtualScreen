import { webview } from '@kit.ArkWeb';
import { util } from '@kit.ArkTS';
import { Theme } from '../../utils/Theme';

/**
 * HVS 3D 车辆控制台
 *
 * 三引擎渲染（顶部可切换）：
 *  - Sketchfab 官方 Viewer（默认）：在线 PBR + 91 材质 + 原生动画，效果最好，需联网
 *  - 本地 Three.js（离线降级）：ArkWeb + WebGL，rawfile 内 M9 模型，无网络可用
 *  - 右上角小窗：ArkUI 原生 Component3D 加载问界 M9 标准版 aito_m9_native.glb
 *
 * ArkTS 通过 WebviewController.runJavaScript 下发指令到 window.HVS，
 * 两种引擎暴露同一套 HVS 接口，切换时业务指令无需改动。
 */
@Component
export struct Car3DView {
  @Prop visible: boolean = false;
  onClose: () => void = () => {};

  private webController: webview.WebviewController = new webview.WebviewController();
  // 原生 Component3D 不支持 Draco，使用 WebP 纹理 + 标准几何的问界 M9（13MB）
  private nativeScene: SceneOptions = {
    scene: $rawfile('models/aito_m9_native.glb'),
    modelType: ModelType.SURFACE
  };

  @State private mode: string = 'vehicle';
  @State private engine: string = 'sketchfab';  // sketchfab（官方在线）| local（离线 Three.js）
  @State private webReady: boolean = false;
  @State private colorHex: string = '#3B82F6';
  @State private lightOn: boolean = true;
  @State private doorOpen: boolean = false;
  @State private cameraPreset: string = 'front45';
  @State private following: number = 42;
  @State private laneOffset: number = 0;
  @State private warning: number = 0;
  @State private speed: number = 72;

  private colorOptions: ColorOption[] = [
    { name: '科技蓝', hex: '#3B82F6' },
    { name: '赛道红', hex: '#EF4444' },
    { name: '极光绿', hex: '#10B981' },
    { name: '紫电', hex: '#8B5CF6' },
    { name: '曜石黑', hex: '#374151' },
    { name: '珍珠白', hex: '#E2E8F0' }
  ];

  private cameraOptions: CameraOption[] = [
    { id: 'front45', label: '前 45°' },
    { id: 'side', label: '侧视' },
    { id: 'front', label: '正视' },
    { id: 'rear', label: '车尾' },
    { id: 'top', label: '俯视' }
  ];

  /**
   * ArkWeb 的 resource:// / file:// 下 fetch/XHR 均无法读取二进制 glb。
   * 由原生侧读取 rawfile 字节 → base64 → 分块 runJavaScript 注入，
   * Web 侧拼合后用 GLTFLoader.parse(ArrayBuffer) 解析，完全绕过网络层。
   * 用非 Draco 版（WebP 纹理 + 标准几何），无需 Draco 解码器。
   */
  private injectCarModel(): void {
    try {
      const ctx = this.getUIContext().getHostContext();
      if (!ctx) { return; }
      const resMgr = ctx.resourceManager;
      const data: Uint8Array = resMgr.getRawFileContentSync('models/aito_m9_native.glb');
      const b64: string = new util.Base64Helper().encodeToStringSync(data);
      const chunkSize = 200000;
      const total = Math.ceil(b64.length / chunkSize);
      this.webController.runJavaScript('HVS.glbBegin(' + total + ')').catch(() => {});
      for (let i = 0; i < total; i++) {
        const chunk: string = b64.substring(i * chunkSize, (i + 1) * chunkSize);
        this.webController.runJavaScript("HVS.glbChunk('" + chunk + "')").catch(() => {});
      }
      this.webController.runJavaScript('HVS.glbEnd()').catch(() => {});
    } catch (e) {
      console.error('[HVS] injectCarModel failed: ' + JSON.stringify(e));
    }
  }

  /** 向 Web 渲染层下发 JS 指令 */
  private eval(script: string): void {
    if (!this.webReady) {
      return;
    }
    try {
      const p = this.webController.runJavaScript(script);
      p.catch(() => { /* 页面切换瞬间忽略 */ });
    } catch (error) {
      return;
    }
  }

  /** 把当前全部状态同步到 Web 层 */
  private applyAll(): void {
    this.eval(`HVS.setMode('${this.mode}')`);
    this.eval(`HVS.setColor('${this.colorHex}')`);
    this.eval(`HVS.setLight(${this.lightOn})`);
    this.eval(`HVS.setDoor(${this.doorOpen})`);
    this.eval(`HVS.setCamera('${this.cameraPreset}')`);
    this.eval(`HVS.setFollowing(${this.following})`);
    this.eval(`HVS.setLaneOffset(${this.laneOffset})`);
    this.eval(`HVS.setWarning(${this.warning})`);
    this.eval(`HVS.setSpeed(${this.speed})`);
  }

  private switchMode(mode: string): void {
    this.mode = mode;
    this.eval(`HVS.setMode('${mode}')`);
  }

  /** 切换 3D 引擎：官方在线 Viewer ↔ 本地离线 Three.js */
  private switchEngine(engine: string): void {
    if (this.engine === engine) {
      return;
    }
    this.engine = engine;
    this.webReady = false;
  }

  /** 当前页面源：官方 viewer 页 / 本地 Three.js 页 */
  private pageSrc(): Resource {
    return this.engine === 'sketchfab'
      ? $rawfile('car3d/sketchfab.html')
      : $rawfile('car3d/index.html');
  }

  build() {
    Column() {
      // ── 顶部栏 ────────────────────────────────────────────
      Row() {
        Row() {
          Text('◈').fontSize(16).fontColor(Theme.ACCENT)
          Text('3D 车辆控制台').fontSize(14).fontColor(Theme.TEXT)
            .fontWeight(FontWeight.Medium).margin({ left: 8 })
        }

        Blank()

        // 模式切换
        Row() {
          Button() {
            Text('车辆控制').fontSize(12)
              .fontColor(this.mode === 'vehicle' ? '#FFFFFF' : Theme.TEXT_DIM)
          }
          .height(32).padding({ left: 14, right: 14 })
          .borderRadius(9)
          .backgroundColor(this.mode === 'vehicle' ? Theme.ACCENT : Theme.SURFACE_3)
          .onClick(() => { this.switchMode('vehicle'); })

          Button() {
            Text('ADAS 辅助驾驶').fontSize(12)
              .fontColor(this.mode === 'adas' ? '#FFFFFF' : Theme.TEXT_DIM)
          }
          .height(32).padding({ left: 14, right: 14 })
          .borderRadius(9).margin({ left: 6 })
          .backgroundColor(this.mode === 'adas' ? Theme.ACCENT_GREEN : Theme.SURFACE_3)
          .onClick(() => { this.switchMode('adas'); })
        }

        Blank()

        // 引擎切换：官方在线 Viewer / 本地离线 Three.js
        Row() {
          Button() {
            Text('官方 Viewer').fontSize(11)
              .fontColor(this.engine === 'sketchfab' ? '#FFFFFF' : Theme.TEXT_DIM)
          }
          .height(32).padding({ left: 12, right: 12 })
          .borderRadius(9)
          .backgroundColor(this.engine === 'sketchfab' ? '#8B5CF6' : Theme.SURFACE_3)
          .onClick(() => { this.switchEngine('sketchfab'); })

          Button() {
            Text('本地 3D').fontSize(11)
              .fontColor(this.engine === 'local' ? '#FFFFFF' : Theme.TEXT_DIM)
          }
          .height(32).padding({ left: 12, right: 12 })
          .borderRadius(9).margin({ left: 6 })
          .backgroundColor(this.engine === 'local' ? Theme.ACCENT : Theme.SURFACE_3)
          .onClick(() => { this.switchEngine('local'); })
        }

        Blank()

        Button() {
          Row() {
            Text('‹').fontSize(22).fontColor('#FFFFFF')
            Text('返回').fontSize(13).fontColor('#FFFFFF').margin({ left: 2 })
          }
        }
        .height(34).padding({ left: 12, right: 14 })
        .borderRadius(9)
        .backgroundColor(Theme.ACCENT)
        .onClick(() => { this.onClose(); })
      }
      // 顶部为系统状态栏留白，避免返回键被状态栏遮挡（全屏浮层必须自行避让）
      .width('100%').height(88)
      .padding({ left: 16, right: 16, top: 34 })
      .backgroundColor('#0E131C')

      // ── 中间：WebGL 场景 + 原生 3D 小窗 ────────────────────
      Stack() {
        Web({
          src: this.pageSrc(),
          controller: this.webController
        })
          .width('100%').height('100%')
          .javaScriptAccess(true)
          .domStorageAccess(true)
          .fileAccess(true)
          .mixedMode(MixedMode.All)
          .backgroundColor(Theme.BG)
          .onConsole((e: OnConsoleEvent) => {
            console.info('[HVS-WEB] ' + e.message);
            return true;
          })
          .onPageEnd(() => {
            this.webReady = true;
            this.applyAll();
            // 仅本地引擎需要注入 rawfile 模型（官方 Viewer 由 iframe 自行联网加载）
            if (this.engine === 'local') {
              this.injectCarModel();
            }
          })

        // 右上角原生渲染小窗（体现 Component3D 原生能力）
        if (this.mode === 'vehicle') {
          Row() {
            Blank()
            Column() {
              Text('原生 Component3D').fontSize(9).fontColor(Theme.ACCENT)
                .width('100%').textAlign(TextAlign.Center).margin({ bottom: 4 })
              Component3D(this.nativeScene)
                .renderWidth('100%').renderHeight('100%')
                .width(116).height(78)
                .borderRadius(8)
                .backgroundColor(Theme.SURFACE)
            }
            .width(128).padding(6)
            .borderRadius(10)
            .backgroundColor('rgba(21,27,38,0.82)')
            .border({ width: 1, color: Theme.DIVIDER })
          }
          .width('100%').height('100%')
          .alignItems(VerticalAlign.Top)
          .margin({ top: 10, right: 12 })
          .hitTestBehavior(HitTestMode.Transparent)
        }
      }
      .layoutWeight(1).width('100%')

      // ── 底部控制栏 ────────────────────────────────────────
      if (this.mode === 'vehicle') {
        this.VehicleControls()
      } else {
        this.AdasControls()
      }
    }
    .width('100%').height('100%')
    .backgroundColor(Theme.BG)
  }

  /** 车辆控制：颜色 / 车灯 / 车门 / 视角 */
  @Builder
  VehicleControls() {
    Column() {
      Row() {
        Text('车身颜色').fontSize(11).fontColor(Theme.TEXT_DIM).width(64)
        ForEach(this.colorOptions, (c: ColorOption) => {
          Column() {
            Circle({ width: 22, height: 22 })
              .fill(c.hex)
              .stroke(this.colorHex === c.hex ? '#FFFFFF' : '#00000000')
              .strokeWidth(2)
          }
          .margin({ right: 10 })
          .onClick(() => {
            this.colorHex = c.hex;
            this.eval(`HVS.setColor('${c.hex}')`);
          })
        }, (c: ColorOption) => c.hex)

        Blank()

        Button() {
          Text(this.lightOn ? '💡 车灯 开' : '💡 车灯 关').fontSize(11)
            .fontColor(this.lightOn ? Theme.ACCENT_AMBER : Theme.TEXT_DIM)
        }
        .height(32).padding({ left: 12, right: 12 }).borderRadius(8)
        .backgroundColor(Theme.SURFACE_3)
        .onClick(() => {
          this.lightOn = !this.lightOn;
          this.eval(`HVS.setLight(${this.lightOn})`);
        })

        Button() {
          Text(this.doorOpen ? '车门 开' : '车门 关').fontSize(11)
            .fontColor(this.doorOpen ? Theme.ACCENT_GREEN : Theme.TEXT_DIM)
        }
        .height(32).padding({ left: 12, right: 12 }).borderRadius(8)
        .backgroundColor(Theme.SURFACE_3).margin({ left: 8 })
        .onClick(() => {
          this.doorOpen = !this.doorOpen;
          this.eval(`HVS.setDoor(${this.doorOpen})`);
        })
      }
      .width('100%')

      Row() {
        Text('视角').fontSize(11).fontColor(Theme.TEXT_DIM).width(64)
        ForEach(this.cameraOptions, (c: CameraOption) => {
          Button() {
            Text(c.label).fontSize(11)
              .fontColor(this.cameraPreset === c.id ? '#FFFFFF' : Theme.TEXT_DIM)
          }
          .height(30).padding({ left: 12, right: 12 }).borderRadius(8)
          .margin({ right: 8 })
          .backgroundColor(this.cameraPreset === c.id ? Theme.ACCENT : Theme.SURFACE_3)
          .onClick(() => {
            this.cameraPreset = c.id;
            this.eval(`HVS.setCamera('${c.id}')`);
          })
        }, (c: CameraOption) => c.id)
      }
      .width('100%').margin({ top: 10 })
    }
    .width('100%').padding({ left: 16, right: 16, top: 12, bottom: 14 })
    .backgroundColor('#0E131C')
    .border({ width: { top: 1 }, color: Theme.DIVIDER })
  }

  /** ADAS：跟车距离 / 车道偏移 / 预警等级 / 车速 */
  @Builder
  AdasControls() {
    Column() {
      Row() {
        Column() {
          Text(`跟车距离  ${Math.round(this.following)} m`).fontSize(11).fontColor(Theme.TEXT_DIM)
          Slider({ value: this.following, min: 5, max: 120, step: 1 })
            .width(190).height(24)
            .selectedColor(Theme.ACCENT_GREEN)
            .onChange((v: number) => {
              this.following = v;
              this.eval(`HVS.setFollowing(${v})`);
            })
        }
        Column() {
          Text(`车速  ${Math.round(this.speed)} km/h`).fontSize(11).fontColor(Theme.TEXT_DIM)
          Slider({ value: this.speed, min: 0, max: 140, step: 1 })
            .width(190).height(24)
            .selectedColor(Theme.ACCENT)
            .onChange((v: number) => {
              this.speed = v;
              this.eval(`HVS.setSpeed(${v})`);
            })
        }.margin({ left: 20 })
        Column() {
          Text(`车道偏移  ${this.laneOffset.toFixed(1)}`).fontSize(11).fontColor(Theme.TEXT_DIM)
          Slider({ value: this.laneOffset, min: -1.6, max: 1.6, step: 0.1 })
            .width(190).height(24)
            .selectedColor(Theme.ACCENT_AMBER)
            .onChange((v: number) => {
              this.laneOffset = v;
              this.eval(`HVS.setLaneOffset(${v})`);
            })
        }.margin({ left: 20 })
      }
      .width('100%')

      Row() {
        Text('预警').fontSize(11).fontColor(Theme.TEXT_DIM).width(48)
        Button() {
          Text('正常').fontSize(11).fontColor(this.warning === 0 ? '#FFFFFF' : Theme.TEXT_DIM)
        }
        .height(30).padding({ left: 14, right: 14 }).borderRadius(8)
        .backgroundColor(this.warning === 0 ? Theme.ACCENT_GREEN : Theme.SURFACE_3)
        .onClick(() => { this.warning = 0; this.eval('HVS.setWarning(0)'); })

        Button() {
          Text('FCW 前碰').fontSize(11).fontColor(this.warning === 1 ? '#FFFFFF' : Theme.TEXT_DIM)
        }
        .height(30).padding({ left: 14, right: 14 }).borderRadius(8).margin({ left: 8 })
        .backgroundColor(this.warning === 1 ? Theme.ACCENT_AMBER : Theme.SURFACE_3)
        .onClick(() => { this.warning = 1; this.eval('HVS.setWarning(1)'); })

        Button() {
          Text('AEB 紧急').fontSize(11).fontColor(this.warning === 2 ? '#FFFFFF' : Theme.TEXT_DIM)
        }
        .height(30).padding({ left: 14, right: 14 }).borderRadius(8).margin({ left: 8 })
        .backgroundColor(this.warning === 2 ? Theme.ACCENT_RED : Theme.SURFACE_3)
        .onClick(() => { this.warning = 2; this.eval('HVS.setWarning(2)'); })
      }
      .width('100%').margin({ top: 10 })
    }
    .width('100%').padding({ left: 16, right: 16, top: 12, bottom: 14 })
    .backgroundColor('#0E131C')
    .border({ width: { top: 1 }, color: Theme.DIVIDER })
  }
}

interface ColorOption {
  name: string;
  hex: string;
}

interface CameraOption {
  id: string;
  label: string;
}
