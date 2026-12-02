import { NavInfo } from '../../data/types';
import { Theme } from '../../utils/Theme';

/**
 * 导航解码卡片
 * 体现 HVS 方案中的「导航解码」环：导航画面以 H264/H265 视频流解码显示，
 * 而非静态图。decodedFrame / codec / fps 字段即解码管线状态。
 */
@Component
export struct NavCard {
  @Prop nav: NavInfo;
  @State private showDecodeInfo: boolean = false;

  private trafficColor(): string {
    if (this.nav.traffic === 'jam') return Theme.ACCENT_RED;
    if (this.nav.traffic === 'slow') return Theme.ACCENT_AMBER;
    return Theme.ACCENT_GREEN;
  }

  private trafficText(): string {
    if (this.nav.traffic === 'jam') return '拥堵';
    if (this.nav.traffic === 'slow') return '缓行';
    return '畅通';
  }

  build() {
    Column() {
      // 顶部：目的地 + 解码标识
      Row() {
        Row() {
          Text('➤').fontSize(18).fontColor(Theme.ACCENT)
            .rotate({ angle: 45 })
          Text(this.nav.destination)
            .fontSize(18).fontColor(Theme.TEXT).fontWeight(FontWeight.Medium)
            .margin({ left: 8 })
        }
        Blank()
        if (this.nav.decodedFrame) {
          Row() {
            Circle().width(6).height(6).fill(Theme.ACCENT_GREEN)
            Text('解码流').fontSize(11).fontColor(Theme.ACCENT_GREEN).margin({ left: 4 })
          }
          .padding({ left: 8, right: 8, top: 4, bottom: 4 })
          .backgroundColor('#10382E')
          .borderRadius(20)
        }
      }
      .width('100%')

      // 中部：模拟导航画面（用渐变道路 + 车道引导体现"解码视频帧"）
      Stack() {
        Column() {
          // 道路抽象
          Column() {
            Row() {
              ForEach([1, 2, 3, 4], (lane: number) => {
                Column() {
                  if (this.nav.laneHint.indexOf(lane) >= 0 && lane === 2) {
                    Text('➤').fontSize(26).fontColor(Theme.ACCENT_GREEN)
                      .rotate({ angle: -90 })
                  } else {
                    Column().width(2).height('100%')
                      .backgroundColor('#4B5563')
                      .margin({ top: 6, bottom: 6 })
                  }
                }
                .layoutWeight(1)
                .justifyContent(FlexAlign.Center)
              })
            }
            .width('70%')
            .height(90)
          }
          .justifyContent(FlexAlign.Center)
        }
        .width('100%').height(96)
        .backgroundColor('#0E1622')
        .borderRadius(Theme.RADIUS_SM)

        // 左下角：下一个动作
        Column() {
          Text(this.nav.nextRoad).fontSize(14).fontColor(Theme.TEXT)
          Text(`${this.nav.nextDistanceM} m`).fontSize(24).fontColor(Theme.TEXT).fontWeight(FontWeight.Bold)
        }
        .alignItems(HorizontalAlign.Start)
        .position({ x: 14, y: 12 })

        // 右下角：解码信息开关
        Column() {
          Text(this.nav.codec).fontSize(12).fontColor(Theme.TEXT_DIM)
          Text(`${this.nav.fps} fps`).fontSize(12).fontColor(Theme.TEXT_DIM)
        }
        .alignItems(HorizontalAlign.End)
        .position({ x: '82%', y: 12 })
        .onClick(() => { this.showDecodeInfo = !this.showDecodeInfo; })
      }
      .width('100%').height(96).margin({ top: 12 })

      if (this.showDecodeInfo) {
        Row() {
          Text(`视频流解码 · ${this.nav.codec} · ${this.nav.fps}fps · 来自虚拟屏 displayId`)
            .fontSize(11).fontColor(Theme.ACCENT)
        }
        .width('100%').padding({ top: 6 })
      }

      // 底部：ETA + 剩余 + 路况
      Row() {
        Column() {
          Text('预计到达').fontSize(11).fontColor(Theme.TEXT_DIM)
          Text(this.nav.eta).fontSize(20).fontColor(Theme.TEXT).fontWeight(FontWeight.Medium)
        }
        .alignItems(HorizontalAlign.Start)
        Column() {
          Text('剩余').fontSize(11).fontColor(Theme.TEXT_DIM)
          Text(`${this.nav.remainKm} km · ${this.nav.remainMin} min`)
            .fontSize(15).fontColor(Theme.TEXT)
        }
        .alignItems(HorizontalAlign.Start)
        Blank()
        Row() {
          Circle().width(8).height(8).fill(this.trafficColor())
          Text(this.trafficText()).fontSize(13).fontColor(this.trafficColor()).margin({ left: 6 })
        }
        .padding({ left: 10, right: 10, top: 5, bottom: 5 })
        .backgroundColor(Theme.SURFACE_3)
        .borderRadius(16)
      }
      .width('100%').margin({ top: 12 })
    }
    .width('100%')
    .padding(Theme.PAD)
    .backgroundColor(Theme.SURFACE)
    .borderRadius(Theme.RADIUS)
    .border({ width: 1, color: Theme.DIVIDER })
  }
}
