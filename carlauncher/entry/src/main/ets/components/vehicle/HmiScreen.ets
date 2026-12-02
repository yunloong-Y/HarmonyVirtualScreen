import { Theme } from '../../utils/Theme';

/**
 * 车机中控大屏（虚拟屏投送内容的高保真预览 + 触控热区）
 * ----------------------------------------------------------------------------
 * 画面是一张 1920×720 的中控桌面设计图（rawfile/hmi/car_hmi_dashboard.png），
 * 上面按卡片真实位置铺了一层透明热区，用来演示两件事：
 *   1. 虚拟屏被投送的车机画面应该长什么样（视觉基线）；
 *   2. 触控回传时，点击坐标如何命中车机侧的交互控件（输入注入的可视化）。
 *
 * 真实工程中，热区坐标与 displayId + surface 的输入注入映射一致：
 *   Track B：uinput / UHID 注入 → 车机侧命中同一控件
 *   Track A：业务协议 {"type":"touch","x":0.54,"y":0.70} 由车机端原生渲染层消费
 */

interface HotZone {
  id: string;
  /** 相对画面的归一化位置与尺寸（百分比字符串，便于随画布缩放） */
  x: string;
  y: string;
  w: string;
  h: string;
  title: string;
  desc: string;
  coord: string;
}

const HOT_ZONES: HotZone[] = [
  { id: 'car', x: '3.2%', y: '13%', w: '31.4%', h: '54%',
    title: '车控 · 3D 车身', desc: '车门 / 空调 / 尾门 / 充电 · 续航 568km · 电量 78%', coord: '0.19, 0.40' },
  { id: 'status', x: '3.2%', y: '68.5%', w: '31.4%', h: '9.5%',
    title: '车况 · 胎压与座舱温度', desc: '胎压 2.4 bar · 舱内 23.5°C', coord: '0.19, 0.73' },
  { id: 'nav', x: '35.2%', y: '13%', w: '37.5%', h: '44%',
    title: '导航 · 公司', desc: '剩余 2.8km / 30 分钟 · 08:46 到达 · 已避让拥堵', coord: '0.54, 0.35' },
  { id: 'media', x: '35.2%', y: '58%', w: '37.5%', h: '21.5%',
    title: '播控 · 晴天', desc: '周杰伦 · 正在播放 · 点击暂停/继续', coord: '0.54, 0.69' },
  { id: 'weather', x: '73.6%', y: '13%', w: '23.2%', h: '16.5%',
    title: '天气 · 晴', desc: '室外 22°C · 空气优 · 杭州', coord: '0.85, 0.21' },
  { id: 'adas', x: '73.6%', y: '31%', w: '23.2%', h: '30%',
    title: '智驾 · 已激活', desc: '车道保持 · 自适应巡航 100km/h · 车距 42m', coord: '0.85, 0.46' },
  { id: 'suggest', x: '73.6%', y: '62%', w: '23.2%', h: '16%',
    title: '小艺建议', desc: '前方拥堵，已为你切换路线 · 语音可继续追问', coord: '0.85, 0.70' },
  { id: 'dock', x: '0%', y: '92%', w: '100%', h: '8%',
    title: 'Dock 栏', desc: '空调 23.5°C · 应用切换 · 迷你播控', coord: '0.50, 0.96' }
];

@Component
export struct HmiScreen {
  onClose: () => void = () => {};
  onZoneTap: (id: string) => void = () => {};

  @State private activeId: string = 'nav';
  @State private tapCount: number = 0;

  private hit(z: HotZone): void {
    this.activeId = z.id;
    this.tapCount += 1;
    this.onZoneTap(z.id);
  }

  private activeZone(): HotZone {
    const found: HotZone | undefined = HOT_ZONES.find((it: HotZone) => it.id === this.activeId);
    return found !== undefined ? found : HOT_ZONES[2];
  }

  build() {
    Stack() {
      // 遮罩底色
      Column().width('100%').height('100%').backgroundColor('#CC060A10')

      Scroll() {
        Row() {
          Column() {
            // ── 标题栏 ─────────────────────────────────────────────
            Row() {
              Column() {
                Text('车机中控大屏').fontSize(17).fontColor(Theme.TEXT).fontWeight(FontWeight.Bold)
                Text('1920×720 · 点击任意卡片模拟触控回传')
                  .fontSize(10).fontColor(Theme.TEXT_DIM).margin({ top: 3 })
              }
              .alignItems(HorizontalAlign.Start)

              Blank()

              Text(`${this.tapCount} 次触控`).fontSize(10).fontColor(Theme.ACCENT)
                .margin({ right: 10 })

              Button('关闭')
                .fontSize(12).fontColor(Theme.TEXT)
                .height(30).padding({ left: 12, right: 12 })
                .backgroundColor(Theme.SURFACE_3).borderRadius(10)
                .onClick(() => { this.onClose(); })
            }
            .width('100%')

            // ── 中控画面 + 热区 ─────────────────────────────────────
            Stack() {
              Image($rawfile('hmi/car_hmi_dashboard.png'))
                .width('100%').height('100%')
                .objectFit(ImageFit.Cover)
                .borderRadius(14)

              ForEach(HOT_ZONES, (z: HotZone) => {
                Column()
                  .position({ x: z.x, y: z.y })
                  .width(z.w).height(z.h)
                  .borderRadius(10)
                  .backgroundColor(this.activeId === z.id ? '#333B82F6' : Color.Transparent)
                  .border({ width: this.activeId === z.id ? 2 : 0, color: '#5CA8FF' })
                  .onClick(() => { this.hit(z); })
              })

              // 外框描边（不拦截点击）
              Column()
                .width('100%').height('100%')
                .border({ width: 1, color: '#33FFFFFF' })
                .borderRadius(14)
                .hitTestBehavior(HitTestMode.None)
            }
            .width('100%')
            .aspectRatio(8 / 3)
            .borderRadius(14)
            .clip(true)
            .margin({ top: 10 })

            // ── 触控结果 ───────────────────────────────────────────
            Row() {
              Column() {
                Row() {
                  Circle().width(7).height(7).fill(Theme.ACCENT_GREEN)
                  Text(`  ${this.activeZone().title}`).fontSize(12).fontColor(Theme.TEXT)
                    .fontWeight(FontWeight.Medium)
                }
                Text(this.activeZone().desc).fontSize(10).fontColor(Theme.TEXT_DIM)
                  .margin({ top: 3 })
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)

              Column() {
                Text('归一化坐标').fontSize(9).fontColor(Theme.TEXT_DIM)
                Text(this.activeZone().coord).fontSize(12).fontColor(Theme.ACCENT)
              }
              .alignItems(HorizontalAlign.End)
            }
            .width('100%')
            .padding(10)
            .margin({ top: 10 })
            .backgroundColor(Theme.SURFACE)
            .borderRadius(12)
            .border({ width: 1, color: Theme.DIVIDER })
          }
          .width('92%')
          .padding(12)
          .backgroundColor('#101722')
          .borderRadius(18)
          .border({ width: 1, color: Theme.DIVIDER })
          .shadow({ radius: 24, color: '#66000000', offsetY: 8 })
        }
        .width('100%')
        .justifyContent(FlexAlign.Center)
      }
      .width('100%')
      .height('100%')
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.None)
    }
    .width('100%')
    .height('100%')
    .alignContent(Alignment.Center)
  }
}
