import { DockApp } from '../../data/types';
import { Theme } from '../../utils/Theme';

/**
 * 车机 Dock 栏
 * 底部固定应用入口，点击切换。车机形态强调大触控目标。
 */
@Component
export struct DockBar {
  @Prop apps: DockApp[];
  @Link activeDock: string;
  onDockClick: (id: string) => void = () => {};

  build() {
    Row() {
      ForEach(this.apps, (app: DockApp) => {
        Column() {
          Stack() {
            Text(app.glyph).fontSize(22)
              .fontColor(this.activeDock === app.id ? '#FFFFFF' : app.color)
          }
          .width(48).height(48)
          .borderRadius(14)
          .backgroundColor(this.activeDock === app.id ? app.color : Theme.SURFACE_3)
          .border({ width: this.activeDock === app.id ? 2 : 0, color: '#FFFFFF' })

          Text(app.label).fontSize(11)
            .fontColor(this.activeDock === app.id ? Theme.TEXT : Theme.TEXT_DIM)
            .margin({ top: 4 })
        }
        .margin({ left: 10, right: 10 })
        .onClick(() => {
          this.activeDock = app.id;
          this.onDockClick(app.id);
        })
      })
    }
    .width('100%')
    .height(88)
    .padding({ left: 12, right: 12, top: 8, bottom: 8 })
    .backgroundColor('#0E131C')
    .border({ width: { top: 1 }, color: Theme.DIVIDER })
  }
}
