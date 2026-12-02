import { WeatherInfo, DayForecast } from '../../data/types';
import { Theme } from '../../utils/Theme';

/**
 * 天气组件（车机负一屏/桌面常见卡片）
 * 当前天气 + 4 日预报 + 湿度/AQI/风力
 */
@Component
export struct WeatherCard {
  @Prop weather: WeatherInfo;

  private aqiText(): string {
    if (this.weather.aqi <= 50) return '优';
    if (this.weather.aqi <= 100) return '良';
    return '轻度污染';
  }

  private aqiColor(): string {
    if (this.weather.aqi <= 50) return Theme.ACCENT_GREEN;
    if (this.weather.aqi <= 100) return Theme.ACCENT_AMBER;
    return Theme.ACCENT_RED;
  }

  build() {
    Column() {
      Row() {
        Text('☀').fontSize(16).fontColor(Theme.ACCENT_AMBER)
        Text('天气 · ' + this.weather.city).fontSize(14).fontColor(Theme.TEXT).fontWeight(FontWeight.Medium)
          .margin({ left: 6 })
        Blank()
        Text(this.weather.wind).fontSize(11).fontColor(Theme.TEXT_DIM)
      }
      .width('100%')

      Row() {
        // 当前温度
        Row() {
          Text(this.weather.glyph).fontSize(46).fontColor(Theme.ACCENT_AMBER)
          Column() {
            Text(`${this.weather.temperature}°`).fontSize(40).fontColor(Theme.TEXT).fontWeight(FontWeight.Bold)
            Text(this.weather.condition).fontSize(12).fontColor(Theme.TEXT_DIM)
          }
          .alignItems(HorizontalAlign.Start).margin({ left: 8 })
        }

        Blank()

        // 4 日预报
        Row() {
          ForEach(this.weather.forecast, (day: DayForecast) => {
            Column() {
              Text(day.day).fontSize(10).fontColor(Theme.TEXT_DIM)
              Text(day.glyph).fontSize(18).fontColor(Theme.ACCENT_AMBER).margin({ top: 2 })
              Text(`${day.high}°`).fontSize(11).fontColor(Theme.TEXT).margin({ top: 2 })
              Text(`${day.low}°`).fontSize(10).fontColor(Theme.TEXT_DIM)
            }
            .margin({ left: 10 })
          })
        }
      }
      .width('100%').margin({ top: 10 })

      Divider().color(Theme.DIVIDER).margin({ top: 10, bottom: 10 })

      Row() {
        Text(`湿度 ${this.weather.humidity}%`).fontSize(11).fontColor(Theme.TEXT_DIM)
        Blank()
        Row() {
          Circle().width(6).height(6).fill(this.aqiColor())
          Text(`AQI ${this.weather.aqi} ${this.aqiText()}`).fontSize(11).fontColor(this.aqiColor()).margin({ left: 4 })
        }
      }
      .width('100%')
    }
    .width('100%')
    .padding(Theme.PAD)
    .backgroundColor(Theme.SURFACE)
    .borderRadius(Theme.RADIUS)
    .border({ width: 1, color: Theme.DIVIDER })
  }
}
