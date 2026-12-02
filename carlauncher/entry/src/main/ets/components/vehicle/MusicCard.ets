import { Track } from '../../data/types';
import { fmtTime } from '../../data/mockData';
import { Theme } from '../../utils/Theme';

/**
 * 音乐播放卡片（听歌）
 * 车机横屏常见形态：封面 + 曲目 + 进度 + 播放控制
 */
@Component
export struct MusicCard {
  @Prop track: Track;
  @Link isPlaying: boolean;
  @Link progress: number;   // 0~100
  @Link trackIndex: number;
  @Prop totalTracks: number;

  build() {
    Column() {
      Row() {
        Text('♫').fontSize(16).fontColor(Theme.ACCENT_PURPLE)
        Text('正在播放').fontSize(14).fontColor(Theme.TEXT).fontWeight(FontWeight.Medium)
          .margin({ left: 6 })
        Blank()
        Text(`${this.trackIndex + 1} / ${this.totalTracks}`).fontSize(12).fontColor(Theme.TEXT_DIM)
      }
      .width('100%')

      Row() {
        // 封面（纯色 + 字形模拟，避免图片资源依赖）
        Stack() {
          Text(this.track.coverGlyph).fontSize(40).fontColor('#FFFFFF')
        }
        .width(84).height(84)
        .backgroundColor(this.track.coverColor)
        .borderRadius(12)

        Column() {
          Text(this.track.title).fontSize(17).fontColor(Theme.TEXT).fontWeight(FontWeight.Medium)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(this.track.artist).fontSize(13).fontColor(Theme.TEXT_DIM).margin({ top: 4 })
          Text(this.track.album).fontSize(11).fontColor(Theme.TEXT_DIM).margin({ top: 2 })

          // 进度条
          Row() {
            Text(fmtTime(this.progress / 100 * this.track.durationSec))
              .fontSize(10).fontColor(Theme.TEXT_DIM)
            Slider({
              value: this.progress,
              min: 0,
              max: 100,
              style: SliderStyle.OutSet
            })
              .layoutWeight(1)
              .height(24)
              .selectedColor(Theme.ACCENT_PURPLE)
              .trackColor(Theme.SURFACE_3)
              .onChange((value: number, mode: SliderChangeMode) => {
                this.progress = value;
              })
            Text(fmtTime(this.track.durationSec))
              .fontSize(10).fontColor(Theme.TEXT_DIM)
          }
          .width('100%').margin({ top: 8 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        .margin({ left: 14 })
      }
      .width('100%').margin({ top: 12 })

      // 播放控制
      Row() {
        Button() {
          Text('◀◀').fontSize(14).fontColor(Theme.TEXT)
        }
        .width(44).height(44).borderRadius(22)
        .backgroundColor(Theme.SURFACE_3)
        .onClick(() => {
          this.trackIndex = (this.trackIndex - 1 + this.totalTracks) % this.totalTracks;
          this.progress = 0;
        })

        Blank()

        Button() {
          Text(this.isPlaying ? '❚❚' : '▶').fontSize(20).fontColor('#FFFFFF')
        }
        .width(56).height(56).borderRadius(28)
        .backgroundColor(Theme.ACCENT_PURPLE)
        .onClick(() => { this.isPlaying = !this.isPlaying; })

        Blank()

        Button() {
          Text('▶▶').fontSize(14).fontColor(Theme.TEXT)
        }
        .width(44).height(44).borderRadius(22)
        .backgroundColor(Theme.SURFACE_3)
        .onClick(() => {
          this.trackIndex = (this.trackIndex + 1) % this.totalTracks;
          this.progress = 0;
        })
      }
      .width('100%').margin({ top: 10 })
    }
    .width('100%')
    .padding(Theme.PAD)
    .backgroundColor(Theme.SURFACE)
    .borderRadius(Theme.RADIUS)
    .border({ width: 1, color: Theme.DIVIDER })
  }
}
