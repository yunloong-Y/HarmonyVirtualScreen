import { AdasInfo } from '../../data/types';
import { Theme } from '../../utils/Theme';

/**
 * ADAS 驾驶辅助卡片（车机近期热门形态）
 * 显示车速、限速、跟车距离、车道偏离、盲区、碰撞预警、驾驶员监测。
 */
@Component
export struct AdasCard {
  @Prop adas: AdasInfo;

  private monitorText(): string {
    if (this.adas.driverMonitor === 'drowsy') return '疲劳驾驶';
    if (this.adas.driverMonitor === 'distracted') return '注意分心';
    return '状态良好';
  }

  private monitorColor(): string {
    if (this.adas.driverMonitor === 'focused') return Theme.ACCENT_GREEN;
    return Theme.ACCENT_AMBER;
  }

  build() {
    Column() {
      Row() {
        Text('◎').fontSize(16).fontColor(Theme.ACCENT_GREEN)
        Text('驾驶辅助 ADAS').fontSize(14).fontColor(Theme.TEXT).fontWeight(FontWeight.Medium)
          .margin({ left: 6 })
        Blank()
        Row() {
          Circle().width(6).height(6).fill(this.monitorColor())
          Text(this.monitorText()).fontSize(11).fontColor(this.monitorColor()).margin({ left: 4 })
        }
      }
      .width('100%')

      // 车速表 + 限速
      Row() {
        Column() {
          Text(`${this.adas.speedKmh}`).fontSize(44).fontColor(Theme.TEXT).fontWeight(FontWeight.Bold)
          Text('km/h').fontSize(12).fontColor(Theme.TEXT_DIM)
        }
        .alignItems(HorizontalAlign.Start)

        Blank()

        // 限速牌（Stack 叠放，避免 Circle 带子组件 / stroke 双参数的兼容性问题）
        Stack() {
          Circle().width(46).height(46).fill('#7F1D1D')
          Circle().width(40).height(40).fill(Color.Transparent)
            .stroke('#FFFFFF')
            .strokeWidth(3)
          Text(`${this.adas.speedLimit}`).fontSize(18).fontColor(Theme.TEXT).fontWeight(FontWeight.Bold)
        }
        .width(46).height(46)
      }
      .width('100%').margin({ top: 8 })

      Divider().color(Theme.DIVIDER).margin({ top: 10, bottom: 10 })

      // 指示灯矩阵
      Row() {
        this.Indicator('跟车距离', `${this.adas.followingDistanceM}m`, Theme.ACCENT)
        this.Indicator('车道保持', this.adas.laneDeparture ? '偏离' : '正常',
          this.adas.laneDeparture ? Theme.ACCENT_RED : Theme.ACCENT_GREEN)
        this.Indicator('左盲区', this.adas.blindSpotLeft ? '预警' : '安全',
          this.adas.blindSpotLeft ? Theme.ACCENT_AMBER : Theme.TEXT_DIM)
        this.Indicator('右盲区', this.adas.blindSpotRight ? '预警' : '安全',
          this.adas.blindSpotRight ? Theme.ACCENT_AMBER : Theme.TEXT_DIM)
        this.Indicator('碰撞预警', this.adas.collisionWarning ? '危险' : '正常',
          this.adas.collisionWarning ? Theme.ACCENT_RED : Theme.ACCENT_GREEN)
      }
      .width('100%').justifyContent(FlexAlign.SpaceBetween)
    }
    .width('100%')
    .padding(Theme.PAD)
    .backgroundColor(Theme.SURFACE)
    .borderRadius(Theme.RADIUS)
    .border({ width: 1, color: Theme.DIVIDER })
  }

  @Builder
  Indicator(label: string, value: string, color: string) {
    Column() {
      Circle().width(8).height(8).fill(color)
      Text(label).fontSize(10).fontColor(Theme.TEXT_DIM).margin({ top: 4 })
      Text(value).fontSize(13).fontColor(color).fontWeight(FontWeight.Medium)
    }
  }
}
