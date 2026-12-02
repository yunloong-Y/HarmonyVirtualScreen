import { NegativeCard, WeatherInfo } from '../../data/types';
import { greeting } from '../../data/mockData';
import { Theme } from '../../utils/Theme';

/**
 * 负一屏（左侧抽屉）
 * 车机常见的信息聚合页：问候、快捷卡片、天气摘要。
 * 通过 translate 动画从左侧滑出/收起。
 */
@Component
export struct NegativeScreen {
  @Prop visible: boolean;
  @Prop cards: NegativeCard[];
  @Prop weather: WeatherInfo;
  onClose: () => void = () => {};

  build() {
    Column() {
      // 顶部问候
      Row() {
        Column() {
          Text(greeting(new Date().getHours())).fontSize(22).fontColor(Theme.TEXT).fontWeight(FontWeight.Medium)
          Text(`${this.weather.city} · ${this.weather.temperature}° ${this.weather.condition}`)
            .fontSize(12).fontColor(Theme.TEXT_DIM).margin({ top: 4 })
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

      Text('快捷服务').fontSize(13).fontColor(Theme.TEXT_DIM).margin({ top: 20, bottom: 10 })

      // 2x2 卡片网格
      Grid() {
        ForEach(this.cards, (card: NegativeCard) => {
          GridItem() {
            Column() {
              Stack() {
                Text(card.glyph).fontSize(24).fontColor('#FFFFFF')
              }
              .width(40).height(40).borderRadius(10).backgroundColor(card.color)
              Text(card.title).fontSize(14).fontColor(Theme.TEXT).margin({ top: 10 })
              Text(card.subtitle).fontSize(11).fontColor(Theme.TEXT_DIM).margin({ top: 3 })
                .maxLines(2)
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
            .padding(14)
            .backgroundColor(Theme.SURFACE)
            .borderRadius(Theme.RADIUS)
            .border({ width: 1, color: Theme.DIVIDER })
          }
        })
      }
      .columnsTemplate('1fr 1fr')
      .rowsTemplate('1fr 1fr')
      .columnsGap(12)
      .rowsGap(12)
      .width('100%')
      .height(240)

      Blank()

      Text('左滑或点击 ✕ 返回桌面').fontSize(11).fontColor(Theme.TEXT_DIM)
    }
    .width(320)
    .height('100%')
    .padding(20)
    .backgroundColor('#0D121B')
    .border({ width: { right: 1 }, color: Theme.DIVIDER })
    .translate({ x: this.visible ? 0 : -340 })
    .opacity(this.visible ? 1 : 0)
    .animation({ duration: 250, curve: Curve.EaseOut })
  }
}
