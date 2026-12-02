import { Theme } from '../utils/Theme';
import { VScreenSession, HvsTrack } from '../data/types';

/**
 * 虚拟屏创建之后的「应用场景」界面
 * ============================================================================
 * 解决演示盲区：过去点虚拟屏只有一个状态+按钮面板，创建后看不到"投了什么、
 * 给谁用、怎么用"。本界面把虚拟屏的产出完整呈现：
 *
 *   ① 实时投屏画布 —— 虚拟屏里正在显示的车机画面（car_hmi_dashboard.png）
 *   ② 投屏 6 环链路 —— 创建→投放→采集→传输→解码→输入 的可观测状态
 *   ③ 应用场景 —— 导航投屏 / 影音娱乐 / 应用流转 / 多屏协同 / 后排娱乐 / 大屏办公
 *      点击场景在画布上高亮对应区域，并说明该场景如何用到虚拟屏
 *   ④ 触控回传 —— 打开 HmiScreen，点击车机控件演示输入注入命中
 */
interface VScenario {
  id: string;
  title: string;
  sub: string;
  glyph: string;
  color: string;
  desc: string;
  api: string;
  zoneName: string;
  zoneX: string;
  zoneY: string;
  zoneW: string;
  zoneH: string;
}

const VS_SCENARIOS: VScenario[] = [
  {
    id: 'nav', title: '导航投屏', sub: '手机 → 中控大屏', glyph: '➤', color: '#10B981',
    desc: '手机 Petal Maps 导航画面投到车机中控屏。虚拟屏作为独立显示目标，导航 App 仍在手机运行，画面经采集编码、车机端解码显示，驾驶视野始终保留车道级引导。',
    api: 'createVirtualScreen → AVScreenCapture → 车机解码',
    zoneName: '画布高亮：导航显示区', zoneX: '35%', zoneY: '12%', zoneW: '38%', zoneH: '45%'
  },
  {
    id: 'media', title: '影音娱乐', sub: '手机 → 中控 + 后排', glyph: '♫', color: '#A78BFA',
    desc: '手机音乐 / 视频投到车机与后排屏，播控指令经输入回传通道返回手机。同一内容多屏同步，后排独立观看不干扰主驾。',
    api: 'setVirtualScreenSurface → StreamSender → 多屏渲染',
    zoneName: '画布高亮：媒体播控区', zoneX: '35%', zoneY: '58%', zoneW: '38%', zoneH: '22%'
  },
  {
    id: 'flow', title: '应用流转', sub: '手机应用接续到车机', glyph: '⇄', color: '#3B82F6',
    desc: '手机上未看完的网页、消息、会议在车机虚拟屏上接续，应用状态无缝流转。手机成为"主机"，虚拟屏就是它的第二块屏。',
    api: '业务协议序列化 → 状态同步 → 车机原生渲染',
    zoneName: '画布高亮：车控 / 状态区', zoneX: '3%', zoneY: '13%', zoneW: '31%', zoneH: '54%'
  },
  {
    id: 'multi', title: '多屏协同', sub: '手机输入 + 车机显示', glyph: '▣', color: '#06B6D4',
    desc: '手机与车机组成协同双屏：手机触控 / 键盘作为输入源，车机大屏作为显示扩展。uinput / UHID 注入让车机侧控件命中与本地一致。',
    api: 'displayId 映射 → uinput/UHID → 输入回传',
    zoneName: '画布高亮：整屏协同', zoneX: '2%', zoneY: '6%', zoneW: '96%', zoneH: '86%'
  },
  {
    id: 'rear', title: '后排娱乐', sub: '投屏到后排头枕屏', glyph: '▶', color: '#F59E0B',
    desc: '长途出行把视频 / 游戏投到后排头枕屏，主驾中控屏保持导航。虚拟屏隔离不同屏幕的内容与音区，各屏互不干扰。',
    api: '多路虚拟屏 → 独立 surface → 分屏投送',
    zoneName: '画布高亮：后排可投内容区', zoneX: '73%', zoneY: '31%', zoneW: '23%', zoneH: '30%'
  },
  {
    id: 'office', title: '大屏办公', sub: '停车场景投屏演示', glyph: '▤', color: '#EC4899',
    desc: '驻车时把手机文档、视频会议画面投到车机大屏，配合触控回传实现大屏浏览与批注，手机保持便携输入。',
    api: 'H264 编码 → UDP/TCP → 车机 FFmpeg/AVPlayer',
    zoneName: '画布高亮：全屏显示区', zoneX: '2%', zoneY: '8%', zoneW: '96%', zoneH: '84%'
  }
];

interface LinkItem {
  num: number;
  label: string;
  sub: string;
  done: boolean;
}

@Component
export struct VScreenScenarios {
  @Prop session: VScreenSession;
  @State private activeIndex: number = 0;
  onClose: () => void = () => {};
  onToggle: () => void = () => {};
  onOpenHmi: () => void = () => {};

  private scene(): VScenario {
    return VS_SCENARIOS[this.activeIndex];
  }

  private links(): LinkItem[] {
    const s = this.session;
    const isB: boolean = s.track === HvsTrack.SYSTEM_LEVEL;
    return [
      { num: 1, label: '创建虚拟屏', sub: isB ? 'screenId=' + s.screenId : '应用逻辑屏', done: s.active },
      { num: 2, label: '窗口投放', sub: s.surfaceBound ? 'surface 已绑定' : '待绑定', done: s.surfaceBound },
      { num: 3, label: '采集编码', sub: s.captureRunning ? s.bitrateKbps + 'kbps' : '待启动', done: s.captureRunning },
      { num: 4, label: '传输', sub: s.active ? 'UDP/TCP' : '待连接', done: s.active },
      { num: 5, label: '解码显示', sub: s.active ? '车机渲染' : '待显示', done: s.active },
      { num: 6, label: '输入回传', sub: s.inputBound ? '已打通' : '业务协议', done: s.inputBound }
    ];
  }

  build() {
    Column() {
      // ── 顶部：标题 + 会话状态 + 关闭 ──────────────────────────
      Row() {
        Column() {
          Text('虚拟屏 · 应用场景').fontSize(20).fontColor('#FFFFFF').fontWeight(FontWeight.Medium)
          Text('创建虚拟屏后，把手机应用投到车机大屏')
            .fontSize(11).fontColor(Theme.TEXT_DIM).margin({ top: 3 })
        }
        .alignItems(HorizontalAlign.Start)

        Blank()

        Row() {
          Circle().width(8).height(8)
            .fill(this.session.active ? Theme.ACCENT_GREEN : Theme.TEXT_DIM)
          Text(this.session.active ? ' 会话运行中' : ' 会话未启动')
            .fontSize(12)
            .fontColor(this.session.active ? Theme.ACCENT_GREEN : Theme.TEXT_DIM)
          Text(this.session.track === HvsTrack.SYSTEM_LEVEL ? ' · Track B' : ' · Track A')
            .fontSize(11).fontColor(Theme.ICE).margin({ left: 8 })
        }
        .padding({ left: 12, right: 12, top: 6, bottom: 6 })
        .backgroundColor('rgba(255,255,255,0.05)')
        .borderRadius(16)
        .margin({ right: 14 })

        Button() {
          Text('✕ 关闭').fontSize(12).fontColor(Theme.TEXT_DIM)
        }
        .height(32).padding({ left: 12, right: 12 })
        .backgroundColor(Theme.SURFACE_3).borderRadius(10)
        .onClick(() => { this.onClose(); })
      }
      .width('100%')

      Divider().color(Theme.DIVIDER).margin({ top: 12, bottom: 14 })

      // ── 主体：左画布 / 右链路+场景 ────────────────────────────
      Row() {
        // ── 左：投屏画布 ──────────────────────────────────────
        Column() {
          Row() {
            Text('① 虚拟屏实时画布').fontSize(13).fontColor(Theme.ICE).fontWeight(FontWeight.Medium)
            Blank()
            Text(this.session.active ? '● LIVE' : '○ IDLE')
              .fontSize(11).fontColor(this.session.active ? Theme.ACCENT_GREEN : Theme.TEXT_DIM)
          }
          .width('100%')

          Stack() {
            Image($rawfile('hmi/car_hmi_dashboard.png'))
              .width('100%').height('100%')
              .objectFit(ImageFit.Cover)

            // 当前场景对应的投屏内容高亮区
            Column()
              .position({ x: this.scene().zoneX, y: this.scene().zoneY })
              .width(this.scene().zoneW).height(this.scene().zoneH)
              .borderRadius(8)
              .border({ width: 2, color: this.scene().color })
              .backgroundColor('rgba(59,130,246,0.10)')

            // 边界描边
            Column()
              .width('100%').height('100%')
              .border({ width: 1, color: 'rgba(255,255,255,0.18)' })
              .hitTestBehavior(HitTestMode.None)
          }
          .width('100%')
          .aspectRatio(8 / 3)
          .borderRadius(12)
          .clip(true)
          .margin({ top: 10 })
          .onClick(() => { this.onOpenHmi(); })

          Text('↑ 点击画布进入「触控回传演示」：点车机控件看输入命中')
            .fontSize(10).fontColor(Theme.TEXT_DIM).margin({ top: 6 })

          // 当前场景说明
          Column() {
            Row() {
              Text(this.scene().glyph).fontSize(16).fontColor(this.scene().color)
              Text('  ' + this.scene().title + ' · ' + this.scene().sub)
                .fontSize(13).fontColor('#FFFFFF').fontWeight(FontWeight.Medium)
            }
            Text(this.scene().desc)
              .fontSize(11).fontColor(Theme.TEXT).margin({ top: 8 }).lineHeight(17)
            Text(this.scene().zoneName)
              .fontSize(10).fontColor(this.scene().color).margin({ top: 6 })
            Text('链路：' + this.scene().api)
              .fontSize(9).fontColor(Theme.TEXT_DIM).margin({ top: 4 })
          }
          .width('100%')
          .padding(12)
          .margin({ top: 10 })
          .backgroundColor('rgba(21,27,38,0.9)')
          .borderRadius(10)
          .border({ width: 1, color: Theme.DIVIDER })

          // 启动/停止 + 触控回传
          Row() {
            Button(this.session.active ? '停止虚拟屏' : '启动虚拟屏')
              .fontSize(13).fontColor('#FFFFFF')
              .height(38).padding({ left: 18, right: 18 })
              .borderRadius(10)
              .backgroundColor(this.session.active ? Theme.ACCENT_RED : Theme.ACCENT)
              .onClick(() => { this.onToggle(); })

            Button('触控回传演示')
              .fontSize(13).fontColor(Theme.TEXT)
              .height(38).padding({ left: 18, right: 18 })
              .borderRadius(10)
              .backgroundColor(Theme.SURFACE_3)
              .margin({ left: 12 })
              .onClick(() => { this.onOpenHmi(); })

            Blank()
            Text('延迟 ' + this.session.latencyMs + 'ms · 码率 ' + this.session.bitrateKbps + 'kbps')
              .fontSize(10).fontColor(Theme.TEXT_DIM)
          }
          .width('100%').margin({ top: 12 })
        }
        .layoutWeight(1.4)
        .padding({ right: 16 })

        // ── 右：6环链路 + 场景列表 ────────────────────────────
        Column() {
          Text('② 投屏 6 环链路').fontSize(13).fontColor(Theme.ICE).fontWeight(FontWeight.Medium)

          Row() {
            ForEach(this.links(), (item: LinkItem, idx: number) => {
              Column() {
                Stack() {
                  Circle().width(24).height(24)
                    .fill(item.done ? Theme.ACCENT_GREEN : Theme.SURFACE_3)
                  Text(item.done ? '✓' : String(item.num))
                    .fontSize(11)
                    .fontColor(item.done ? '#FFFFFF' : Theme.TEXT_DIM)
                    .fontWeight(FontWeight.Bold)
                }
                Text(item.label).fontSize(9).fontColor(Theme.TEXT).margin({ top: 4 })
                Text(item.sub).fontSize(8)
                  .fontColor(item.done ? Theme.ACCENT_GREEN : Theme.TEXT_DIM)
                  .margin({ top: 2 }).maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
              }
              .width('15%')
            }, (item: LinkItem) => String(item.num))
          }
          .width('100%').justifyContent(FlexAlign.SpaceBetween).margin({ top: 10 })

          Divider().color(Theme.DIVIDER).margin({ top: 14, bottom: 12 })

          Text('③ 应用场景（点击切换）').fontSize(13).fontColor(Theme.ICE).fontWeight(FontWeight.Medium)

          Scroll() {
            Column() {
              ForEach(VS_SCENARIOS, (s: VScenario, idx: number) => {
                Row() {
                  Column() {
                    Text(s.glyph).fontSize(18).fontColor('#FFFFFF')
                  }
                  .width(38).height(38).borderRadius(10)
                  .backgroundColor(s.color)
                  .justifyContent(FlexAlign.Center)

                  Column() {
                    Text(s.title).fontSize(12)
                      .fontColor(this.activeIndex === idx ? s.color : '#FFFFFF')
                      .fontWeight(FontWeight.Medium)
                    Text(s.sub).fontSize(10).fontColor(Theme.TEXT_DIM).margin({ top: 2 })
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)
                  .margin({ left: 10 })

                  Text(this.activeIndex === idx ? '●' : '○')
                    .fontSize(12)
                    .fontColor(this.activeIndex === idx ? s.color : Theme.TEXT_DIM)
                }
                .width('100%')
                .padding({ left: 10, right: 10, top: 9, bottom: 9 })
                .margin({ bottom: 8 })
                .backgroundColor(this.activeIndex === idx ? 'rgba(59,130,246,0.16)' : 'rgba(255,255,255,0.04)')
                .borderRadius(10)
                .border({
                  width: this.activeIndex === idx ? 1 : 0,
                  color: s.color
                })
                .onClick(() => { this.activeIndex = idx; })
              }, (s: VScenario) => s.id)
            }
            .width('100%')
          }
          .width('100%')
          .layoutWeight(1)
          .scrollBar(BarState.Off)
          .edgeEffect(EdgeEffect.None)
          .margin({ top: 10 })
        }
        .layoutWeight(1)
      }
      .width('100%')
      .layoutWeight(1)
    }
    .width('100%').height('100%')
    .padding(22)
    .backgroundColor('rgba(3,7,16,0.98)')
  }
}
