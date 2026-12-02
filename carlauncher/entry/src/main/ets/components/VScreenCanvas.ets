import { VScreenSession } from '../data/types';
import { Theme } from '../utils/Theme';

/**
 * 虚拟屏画布（Track A 应用级方案的可视化载体）
 * ----------------------------------------------------------------------------
 * 演示「主屏与投屏独立」：这块画布代表"主设备创建的独立显示目标"，
 * 车机 UI（导航/音乐/ADAS/天气）被渲染到这里，再由窗口/业务协议投给车机端。
 *
 * 真实工程中这块区域对应：
 *   - Track A：应用内 XComponent/Canvas + 业务协议序列化
 *   - Track B：setVirtualScreenSurface(screenId, surfaceId) 绑定的 surface
 *
 * 画布内展示的是投送目标的高保真中控桌面（rawfile/hmi/car_hmi_dashboard.png），
 * 点击可放大为带触控热区的全屏预览（HmiScreen）。
 */
@Component
export struct VScreenCanvas {
  @Prop session: VScreenSession;
  @Prop activeDock: string;
  onExpand: () => void = () => {};

  build() {
    Column() {
      // 画布标题栏（模拟 display 元信息）
      Row() {
        Row() {
          Circle().width(8).height(8).fill(this.session.active ? Theme.ACCENT_GREEN : Theme.TEXT_DIM)
          Text('  VIRTUAL DISPLAY · HVS_CAR_VSCREEN').fontSize(11).fontColor(Theme.TEXT_DIM)
        }
        Blank()
        Text(`${this.session.width}×${this.session.height} @${this.session.density}x`)
          .fontSize(11).fontColor(Theme.TEXT_DIM)
        Text(' 全屏 ⤢').fontSize(11).fontColor(Theme.ACCENT)
      }
      .width('100%')
      .onClick(() => { this.onExpand(); })

      // 画布内容：投送目标的车机中控桌面
      Stack() {
        Image($rawfile('hmi/car_hmi_dashboard.png'))
          .width('100%').height('100%')
          .objectFit(ImageFit.Contain)
          .backgroundColor('#0E1622')

        // 左上角状态角标
        Row() {
          Text(this.session.active ? '● LIVE' : '○ IDLE').fontSize(10)
            .fontColor(this.session.active ? Theme.ACCENT_GREEN : Theme.TEXT_DIM)
          Text(` · ${this.activeDock}`).fontSize(10).fontColor(Theme.TEXT_DIM)
        }
        .padding({ left: 8, right: 8, top: 3, bottom: 3 })
        .backgroundColor('#CC0B0E14')
        .borderRadius(6)
        .position({ x: 8, y: 8 })

        // 右下角尺寸角标
        Text('中控大屏 · 1920×720')
          .fontSize(10).fontColor(Theme.TEXT_DIM)
          .padding({ left: 8, right: 8, top: 3, bottom: 3 })
          .backgroundColor('#CC0B0E14')
          .borderRadius(6)
          .position({ x: '62%', y: 76 })
      }
      .width('100%').height(100)
      .borderRadius(10)
      .margin({ top: 8 })
      .border({ width: 1, color: this.session.active ? Theme.ACCENT_GREEN : Theme.DIVIDER })
      .clip(true)
      .onClick(() => { this.onExpand(); })
    }
    .width('100%')
    .padding(12)
    .backgroundColor(Theme.SURFACE)
    .borderRadius(Theme.RADIUS_SM)
    .border({ width: 1, color: Theme.DIVIDER })
  }
}
