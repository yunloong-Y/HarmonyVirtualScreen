import { HvsTrack, VScreenSession } from '../data/types';
import { Theme } from '../utils/Theme';

/**
 * 虚拟屏方案可视化面板
 * ----------------------------------------------------------------------------
 * 把 HVS 方案的「投屏 6 环链路」做成可观测状态条，让演示时一眼看出：
 *   主设备创建虚拟屏 → 窗口投放 → 画面采集编码 → 传输 → 车机解码显示 → 输入回传
 * 并标注当前运行轨道（Track A 应用级 / Track B 系统级）。
 */
export interface PipelineStep {
  label: string;
  sub: string;
  done: boolean;
  api: string;
}

@Component
export struct VScreenPipeline {
  @Prop session: VScreenSession;
  @Prop visible: boolean;
  onClose: () => void = () => {};

  private steps(): PipelineStep[] {
    const s = this.session;
    const isB: boolean = s.track === HvsTrack.SYSTEM_LEVEL;
    return [
      { label: '1 创建虚拟屏', sub: isB ? `screenId=${s.screenId}` : '应用内逻辑屏',
        done: s.active, api: isB ? 'createVirtualScreen()' : 'AppCanvas' },
      { label: '2 窗口投放', sub: s.surfaceBound ? 'surface 已绑定' : '待绑定',
        done: s.surfaceBound, api: 'setVirtualScreenSurface()' },
      { label: '3 采集编码', sub: s.captureRunning ? `${s.bitrateKbps}kbps` : '待启动',
        done: s.captureRunning, api: 'AVScreenCapture' },
      { label: '4 传输', sub: s.active ? 'UDP/TCP/HDC' : '待连接',
        done: s.active, api: 'StreamSender' },
      { label: '5 解码显示', sub: s.active ? '车机端渲染' : '待显示',
        done: s.active, api: 'FFmpeg/AVPlayer' },
      { label: '6 输入回传', sub: s.inputBound ? '已打通' : '业务协议',
        done: s.inputBound, api: 'uinput/UHID' }
    ];
  }

  build() {
    if (this.visible) {
      Column() {
        // 标题栏
        Row() {
          Column() {
            Text('虚拟屏投屏方案 · 链路状态').fontSize(18).fontColor(Theme.TEXT).fontWeight(FontWeight.Medium)
            Text(this.session.track === HvsTrack.SYSTEM_LEVEL
              ? 'Track B · 系统级虚拟屏' : 'Track A · 应用级远程 UI')
              .fontSize(12)
              .fontColor(this.session.track === HvsTrack.SYSTEM_LEVEL ? Theme.ACCENT_GREEN : Theme.ACCENT)
              .margin({ top: 3 })
          }
          .alignItems(HorizontalAlign.Start)
          Blank()
          Button() {
            Text('✕').fontSize(14).fontColor(Theme.TEXT_DIM)
          }
          .width(32).height(32).borderRadius(16)
          .backgroundColor(Theme.SURFACE_3)
          .onClick(() => this.onClose())
        }
        .width('100%')

        // 6 环链路
        Row() {
          ForEach(this.steps(), (step: PipelineStep, index: number) => {
            Row() {
              Column() {
                Stack() {
                  Circle()
                    .width(30).height(30)
                    .fill(step.done ? Theme.ACCENT_GREEN : Theme.SURFACE_3)
                  Text(step.done ? '✓' : `${index + 1}`)
                    .fontSize(14).fontColor(step.done ? '#FFFFFF' : Theme.TEXT_DIM)
                    .fontWeight(FontWeight.Bold)
                }
                Text(step.label).fontSize(10).fontColor(Theme.TEXT).margin({ top: 6 })
                  .width(76).textAlign(TextAlign.Center)
                Text(step.sub).fontSize(9).fontColor(step.done ? Theme.ACCENT_GREEN : Theme.TEXT_DIM)
                  .margin({ top: 2 }).width(80).textAlign(TextAlign.Center)
                Text(step.api).fontSize(8).fontColor('#64748B')
                  .margin({ top: 2 }).width(88).textAlign(TextAlign.Center)
              }
              .width(96)
              if (index < 5) {
                Column()
                  .width(14).height(2)
                  .backgroundColor(step.done ? Theme.ACCENT_GREEN : Theme.SURFACE_3)
                  .margin({ top: -34 })
              }
            }
          })
        }
        .width('100%').justifyContent(FlexAlign.SpaceBetween).margin({ top: 24 })

        Divider().color(Theme.DIVIDER).margin({ top: 20, bottom: 14 })

        // 遥测数据
        Row() {
          this.Telemetry('端到端延迟', `${this.session.latencyMs} ms`)
          this.Telemetry('视频码率', `${this.session.bitrateKbps} kbps`)
          this.Telemetry('虚拟屏尺寸', `${this.session.width}×${this.session.height}`)
          this.Telemetry('会话状态', this.session.active ? '运行中' : '未启动')
        }
        .width('100%').justifyContent(FlexAlign.SpaceBetween)
      }
      .width('100%')
      .padding(20)
      .backgroundColor(Theme.SURFACE)
      .borderRadius(Theme.RADIUS)
      .border({ width: 1, color: Theme.DIVIDER })
      .margin({ bottom: 12 })
    }
  }

  @Builder
  Telemetry(label: string, value: string) {
    Column() {
      Text(label).fontSize(10).fontColor(Theme.TEXT_DIM)
      Text(value).fontSize(15).fontColor(Theme.TEXT).fontWeight(FontWeight.Medium).margin({ top: 3 })
    }
    .alignItems(HorizontalAlign.Start)
  }
}
