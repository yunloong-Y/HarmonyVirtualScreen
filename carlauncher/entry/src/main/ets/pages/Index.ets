import { Theme } from '../utils/Theme';
import { VScreenSession, DockApp } from '../data/types';
import { PLAYLIST, DEFAULT_NAV, DEFAULT_ADAS, DEFAULT_WEATHER, DOCK_APPS, NEGATIVE_CARDS } from '../data/mockData';
import { VirtualScreenManager } from '../virtualscreen/VirtualScreenManager';
import { NavCard } from '../components/vehicle/NavCard';
import { WeatherCard } from '../components/vehicle/WeatherCard';
import { NegativeScreen } from '../components/vehicle/NegativeScreen';
import { Car3DView } from '../components/vehicle/Car3DView';
import { VScreenScenarios } from '../components/VScreenScenarios';
import { HmiScreen } from '../components/vehicle/HmiScreen';

/**
 * HVS CarLauncher · 问界 M9 鸿蒙座舱桌面
 * ----------------------------------------------------------------------------
 * 视觉参照 M9 真机中控实拍：
 *   · 深蓝星空 + 中央 AITO 星环倒影壁纸
 *   · 顶部状态栏：语音 / 温度 / 时间 / 信号
 *   · 中部半透明桌面卡片（导航 / 音乐 / 天气 / 虚拟屏链路）
 *   · 底部双层：彩色应用 Dock + 空调控制栏（左/右温度、风量、座椅、音量）
 *
 * 点击 Dock 应用可打开对应详情面板；3D 车模 / 虚拟屏 / 负一屏入口保留，
 * 组合展示鸿蒙座舱视觉与 HVS 虚拟屏方案。
 */
@Entry
@Component
struct Index {
  // ── 时间 ──────────────────────────────────────────────────────
  @State private clock: string = '';
  @State private dateText: string = '';
  private timerId: number = -1;

  // ── 桌面状态 ──────────────────────────────────────────────────
  @State private isPlaying: boolean = true;
  @State private progress: number = 32;
  @State private trackIndex: number = 0;
  @State private activeDock: string = 'nav';
  @State private activePanel: string = '';          // 打开的详情面板：nav/music/weather/vscreen
  @State private negScreenVisible: boolean = false;
  @State private car3dVisible: boolean = false;
  @State private vscreenScenariosVisible: boolean = false;
  @State private hmiScreenVisible: boolean = false;

  // ── 空调控制（M9 底部栏）───────────────────────────────────────
  @State private tempLeft: number = 17.5;
  @State private tempRight: number = 17.5;
  @State private fanSpeed: number = 3;
  @State private airOn: boolean = true;

  // ── 虚拟屏会话 ────────────────────────────────────────────────
  @State private session: VScreenSession = VirtualScreenManager.getInstance().getSession();

  // ── 动态数据 ──────────────────────────────────────────────────
  @State private speedKmh: number = DEFAULT_ADAS.speedKmh;

  aboutToAppear(): void {
    this.updateClock();
    this.timerId = setInterval(() => {
      this.updateClock();
      this.tick();
    }, 1000);
  }

  aboutToDisappear(): void {
    if (this.timerId >= 0) {
      clearInterval(this.timerId);
    }
  }

  private updateClock(): void {
    const now = new Date();
    const hh = now.getHours().toString().padStart(2, '0');
    const mm = now.getMinutes().toString().padStart(2, '0');
    this.clock = `${hh}:${mm}`;
    const week = ['周日', '周一', '周二', '周三', '周四', '周五', '周六'][now.getDay()];
    this.dateText = `${now.getMonth() + 1}月${now.getDate()}日 ${week}`;
  }

  private tick(): void {
    if (this.isPlaying) {
      this.progress += 0.4;
      if (this.progress >= 100) {
        this.progress = 0;
        this.trackIndex = (this.trackIndex + 1) % PLAYLIST.length;
      }
    }
    this.speedKmh = DEFAULT_ADAS.speedKmh + Math.round(Math.sin(Date.now() / 8000) * 3);
    if (this.session.active) {
      VirtualScreenManager.getInstance().updateTelemetry(
        18 + Math.round(Math.abs(Math.sin(Date.now() / 5000)) * 6)
      );
      this.session = VirtualScreenManager.getInstance().getSession();
    }
  }

  /** 启动/停止虚拟屏会话（双轨降级） */
  private async toggleVScreen(): Promise<void> {
    const mgr = VirtualScreenManager.getInstance();
    if (this.session.active) {
      await mgr.stop();
      this.session = mgr.getSession();
    } else {
      const s = await mgr.start(1920, 720, 2.0, 'hvs-car-surface');
      mgr.markCapture(true, 6000);
      mgr.markInput(true);
      this.session = mgr.getSession();
    }
  }

  /** Dock 点击分发 */
  private onDockClick(id: string): void {
    this.activeDock = id;
    switch (id) {
      case 'car3d':
        this.car3dVisible = true;
        break;
      case 'vscreen':
        // 打开「虚拟屏应用场景」完整界面（画布/链路/6大场景/触控回传）
        this.vscreenScenariosVisible = true;
        this.activePanel = '';
        break;
      case 'nav':
        this.activePanel = this.activePanel === 'nav' ? '' : 'nav';
        break;
      case 'music':
      case 'bluetooth':
        this.activePanel = this.activePanel === 'music' ? '' : 'music';
        break;
      case 'weather':
        this.activePanel = this.activePanel === 'weather' ? '' : 'weather';
        break;
      case 'settings':
      case 'apps':
      case 'car':
        this.negScreenVisible = !this.negScreenVisible;
        break;
      default:
        this.activePanel = '';
        break;
    }
  }

  build() {
    Stack() {
      // ── 1. M9 星环壁纸 ────────────────────────────────────────
      Image($rawfile('wallpaper/m9_desktop.png'))
        .width('100%').height('100%')
        .objectFit(ImageFit.Cover)

      // 壁纸上方轻渐变，保证顶部/底部文字可读
      Column()
        .width('100%').height('100%')
        .linearGradient({
          angle: 180,
          colors: [['#030710', 0.0], ['rgba(0,0,0,0)', 0.28], ['rgba(0,0,0,0)', 0.62], ['rgba(3,7,16,0.8)', 1.0]]
        })

      // ── 2. 桌面主体 ────────────────────────────────────────────
      Column() {
        this.StatusBar()

        // 中部：桌面卡片区（壁纸星环在卡片间仍可见）
        Row() {
          Column() {
            this.DesktopCard('NAV', '➤', DEFAULT_NAV.destination,
              `${DEFAULT_NAV.remainKm}km · ${DEFAULT_NAV.remainMin}分钟`, Theme.ICE, 'nav')
            this.DesktopCard('MUSIC', '♫', PLAYLIST[this.trackIndex].title,
              PLAYLIST[this.trackIndex].artist, '#A78BFA', 'music')
          }
          .layoutWeight(1)

          Column() {
            this.DesktopCard('WEATHER', '☀', `${DEFAULT_WEATHER.city} ${DEFAULT_WEATHER.temperature}°`,
              DEFAULT_WEATHER.condition, Theme.ACCENT_AMBER, 'weather')
            this.DesktopCard('HVS', '▣', this.session.active ? '虚拟屏 · 运行中' : '虚拟屏 · 未启动',
              this.session.active ? `${this.session.latencyMs}ms · ${this.session.bitrateKbps}kbps` : '点击启动投屏链路',
              Theme.ACCENT_PURPLE, 'vscreen')
          }
          .layoutWeight(1)
        }
        .width('100%')
        .padding({ left: 24, right: 24, top: 6 })
        .justifyContent(FlexAlign.Start)
        .alignItems(VerticalAlign.Top)
        .layoutWeight(1)

        // 底部：Dock + 空调栏
        this.DesktopDock()
        this.ClimateBar()
      }
      .width('100%').height('100%')

      // ── 3. 详情面板浮层 ───────────────────────────────────────
      if (this.activePanel.length > 0) {
        this.PanelOverlay()
      }

      // ── 4. 负一屏 ─────────────────────────────────────────────
      NegativeScreen({
        visible: this.negScreenVisible,
        cards: NEGATIVE_CARDS,
        weather: DEFAULT_WEATHER,
        onClose: () => { this.negScreenVisible = false; }
      })

      // ── 5. 3D 车辆控制台 ──────────────────────────────────────
      if (this.car3dVisible) {
        Car3DView({
          visible: this.car3dVisible,
          onClose: () => { this.car3dVisible = false; }
        })
      }

      // ── 6. 虚拟屏应用场景（创建后投什么/给谁用/怎么用）─────────
      if (this.vscreenScenariosVisible) {
        VScreenScenarios({
          session: this.session,
          onClose: () => { this.vscreenScenariosVisible = false; },
          onToggle: () => { this.toggleVScreen(); },
          onOpenHmi: () => { this.hmiScreenVisible = true; }
        })
      }

      // ── 7. 触控回传演示（点击车机控件 → 输入注入命中）──────────
      if (this.hmiScreenVisible) {
        HmiScreen({
          onClose: () => { this.hmiScreenVisible = false; },
          onZoneTap: (id: string) => {
            // 演示输入回传：命中控件后回传坐标（真实项目走 uinput/UHID 或业务协议）
            console.info(`[HVS] touch feedback zone=${id}`);
          }
        })
      }
    }
    .width('100%').height('100%')
    .backgroundColor(Theme.BG_DEEP)
  }

  // ── 顶部状态栏 ────────────────────────────────────────────────
  @Builder
  StatusBar() {
    Row() {
      Row() {
        Text('◌').fontSize(15).fontColor(Theme.ICE)
        Text(' 21°').fontSize(12).fontColor(Theme.TEXT_DIM).margin({ left: 4 })
        Text('  ·  小艺在线').fontSize(12).fontColor(Theme.TEXT_DIM)
      }

      Blank()

      Column() {
        Text(this.clock).fontSize(24).fontColor('#FFFFFF').fontWeight(FontWeight.Lighter)
        Text(this.dateText).fontSize(10).fontColor(Theme.TEXT_DIM).margin({ top: -2 })
      }
      .alignItems(HorizontalAlign.Center)

      Blank()

      Row() {
        Text('◁̸').fontSize(13).fontColor(Theme.TEXT_DIM)
        Text('ᛒ').fontSize(13).fontColor(Theme.TEXT_DIM).margin({ left: 12 })
        Text('◕').fontSize(13).fontColor(Theme.TEXT_DIM).margin({ left: 12 })
        Text('▮▮▮').fontSize(11).fontColor(Theme.TEXT).margin({ left: 12 })
        Text('4G').fontSize(11).fontColor(Theme.TEXT).margin({ left: 6 })
        Text(`${this.speedKmh}`).fontSize(11).fontColor(Theme.ACCENT_GREEN).margin({ left: 10 })
        Text('km/h').fontSize(9).fontColor(Theme.TEXT_DIM).margin({ left: 2 })
      }
    }
    .width('100%').height(58)
    .padding({ left: 24, right: 24, top: 8 })
  }

  // ── 桌面小卡片 ────────────────────────────────────────────────
  @Builder
  DesktopCard(tag: string, glyph: string, title: string, sub: string, color: string, id: string) {
    Row() {
      Column() {
        Text(glyph).fontSize(26).fontColor(color)
      }
      .width(46).height(46).borderRadius(12)
      .backgroundColor('rgba(255,255,255,0.08)')
      .justifyContent(FlexAlign.Center)

      Column() {
        Text(tag).fontSize(9).fontColor(color).letterSpacing(1)
        Text(title).fontSize(13).fontColor('#FFFFFF').fontWeight(FontWeight.Medium)
          .margin({ top: 2 }).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(sub).fontSize(10).fontColor(Theme.TEXT_DIM).margin({ top: 2 })
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      .margin({ left: 12 })
    }
    .width('94%').height(74)
    .padding({ left: 12, right: 12 })
    .backgroundColor('rgba(16,28,46,0.60)')
    .borderRadius(14)
    .border({ width: 1, color: 'rgba(255,255,255,0.07)' })
    .margin({ bottom: 10, left: 8 })
    .focusable(false)
    .onClick(() => { this.onDockClick(id); })
  }

  // ── 底部 Dock（彩色圆角图标）────────────────────────────────────
  @Builder
  DesktopDock() {
    Row() {
      ForEach(DOCK_APPS, (app: DockApp) => {
        Column() {
          Text(app.glyph).fontSize(24).fontColor('#FFFFFF')
            .width(52).height(52).borderRadius(Theme.RADIUS_ICON)
            .backgroundColor(app.color)
            .textAlign(TextAlign.Center)
          Text(app.label).fontSize(10).fontColor(Theme.TEXT_DIM).margin({ top: 5 })
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .width(72)
        .opacity(this.activeDock === app.id ? 1.0 : 0.82)
        .onClick(() => { this.onDockClick(app.id); })
      }, (app: DockApp) => app.id)
    }
    .width('100%')
    .justifyContent(FlexAlign.Center)
    .padding({ left: 16, right: 16, top: 10, bottom: 8 })
  }

  // ── 空调控制栏（M9 底部固定栏）─────────────────────────────────
  @Builder
  ClimateBar() {
    Row() {
      Text('⌁').fontSize(18).fontColor(Theme.ICE)
      Text('AUTO').fontSize(11).fontColor(Theme.ICE).margin({ left: 6 })

      Blank()

      // 左温度
      Row() {
        Text('‹').fontSize(16).fontColor(Theme.TEXT_DIM)
          .onClick(() => { this.tempLeft = Math.max(16, this.tempLeft - 0.5); })
        Text(`${this.tempLeft.toFixed(1)}°`).fontSize(15).fontColor('#FFFFFF').margin({ left: 4, right: 4 })
        Text('›').fontSize(16).fontColor(Theme.TEXT_DIM)
          .onClick(() => { this.tempLeft = Math.min(30, this.tempLeft + 0.5); })
      }

      Text('❄').fontSize(16).fontColor(Theme.ICE).margin({ left: 20 })
        .onClick(() => { this.airOn = !this.airOn; })
      Text(` 风速 ${this.fanSpeed}`).fontSize(11).fontColor(Theme.TEXT_DIM)

      // 右温度
      Row() {
        Text('‹').fontSize(16).fontColor(Theme.TEXT_DIM).margin({ left: 20 })
          .onClick(() => { this.tempRight = Math.max(16, this.tempRight - 0.5); })
        Text(`${this.tempRight.toFixed(1)}°`).fontSize(15).fontColor('#FFFFFF').margin({ left: 4, right: 4 })
        Text('›').fontSize(16).fontColor(Theme.TEXT_DIM)
          .onClick(() => { this.tempRight = Math.min(30, this.tempRight + 0.5); })
      }

      Blank()

      Text('♨').fontSize(16).fontColor(Theme.TEXT_DIM).margin({ right: 16 })
      Text('◈').fontSize(16).fontColor(Theme.ICE).margin({ right: 16 })
        .onClick(() => { this.car3dVisible = true; })
      Text('♪').fontSize(17).fontColor(Theme.TEXT)
    }
    .width('100%').height(52)
    .padding({ left: 24, right: 24 })
    .backgroundColor('rgba(10,20,36,0.8)')
    .border({ width: { top: 1 }, color: 'rgba(255,255,255,0.07)' })
  }

  // ── 详情面板浮层 ──────────────────────────────────────────────
  @Builder
  PanelOverlay() {
    Column() {
      Row() {
        Text(this.panelTitle()).fontSize(14).fontColor('#FFFFFF').fontWeight(FontWeight.Medium)
        Blank()
        Button() {
          Text('✕ 关闭').fontSize(11).fontColor(Theme.TEXT_DIM)
        }
        .height(28).padding({ left: 10, right: 10 }).borderRadius(8)
        .backgroundColor(Theme.SURFACE_3)
        .onClick(() => { this.activePanel = ''; })
      }
      .width('100%').margin({ bottom: 12 })

      if (this.activePanel === 'nav') {
        NavCard({ nav: DEFAULT_NAV })
      } else if (this.activePanel === 'weather') {
        WeatherCard({ weather: DEFAULT_WEATHER })
      } else if (this.activePanel === 'music') {
        this.MusicPanel()
      } else if (this.activePanel === 'vscreen') {
        this.VScreenPanel()
      }
    }
    .width('56%').height('72%')
    .padding(18)
    .backgroundColor('rgba(12,23,40,0.94)')
    .borderRadius(18)
    .border({ width: 1, color: 'rgba(255,255,255,0.10)' })
    .shadow({ radius: 30, color: 'rgba(0,0,0,0.6)', offsetY: 12 })
  }

  @Builder
  MusicPanel() {
    Column() {
      Text(PLAYLIST[this.trackIndex].coverGlyph).fontSize(64)
        .fontColor(PLAYLIST[this.trackIndex].coverColor)
        .width(120).height(120).borderRadius(20)
        .backgroundColor(PLAYLIST[this.trackIndex].coverColor + '22')
        .textAlign(TextAlign.Center)
      Text(PLAYLIST[this.trackIndex].title).fontSize(18).fontColor('#FFFFFF').margin({ top: 16 })
      Text(PLAYLIST[this.trackIndex].artist).fontSize(12).fontColor(Theme.TEXT_DIM).margin({ top: 4 })
      Row() {
        Button('⏮').onClick(() => {
          this.trackIndex = (this.trackIndex - 1 + PLAYLIST.length) % PLAYLIST.length;
        })
        Button(this.isPlaying ? '⏸' : '▶').margin({ left: 16 })
          .onClick(() => { this.isPlaying = !this.isPlaying; })
        Button('⏭').margin({ left: 16 }).onClick(() => {
          this.trackIndex = (this.trackIndex + 1) % PLAYLIST.length;
        })
      }.margin({ top: 20 })
    }.width('100%').justifyContent(FlexAlign.Center).layoutWeight(1)
  }

  @Builder
  VScreenPanel() {
    Column() {
      Text(this.session.active ? '● 虚拟屏会话运行中' : '○ 虚拟屏未启动')
        .fontSize(15).fontColor(this.session.active ? Theme.ACCENT_GREEN : Theme.TEXT_DIM)
      Text(`轨道：${this.session.track === 1 ? 'Track B 系统级' : 'Track A 应用级'}`)
        .fontSize(12).fontColor(Theme.TEXT).margin({ top: 12 })
      Text(`画布：${this.session.width}×${this.session.height} @${this.session.density}x`)
        .fontSize(12).fontColor(Theme.TEXT).margin({ top: 6 })
      Text(`延迟：${this.session.latencyMs}ms  ·  码率：${this.session.bitrateKbps}kbps`)
        .fontSize(12).fontColor(Theme.TEXT).margin({ top: 6 })
      Button(this.session.active ? '停止虚拟屏' : '启动虚拟屏')
        .fontSize(13).fontColor('#FFFFFF')
        .width('80%').height(40).borderRadius(10)
        .backgroundColor(this.session.active ? Theme.ACCENT_RED : Theme.ACCENT)
        .margin({ top: 20 })
        .onClick(() => { this.toggleVScreen(); })
    }.width('100%').justifyContent(FlexAlign.Center).layoutWeight(1)
  }

  private panelTitle(): string {
    if (this.activePanel === 'nav') return '导航 · Petal Maps';
    if (this.activePanel === 'music') return '音乐 · HUAWEI SOUND';
    if (this.activePanel === 'weather') return '天气';
    if (this.activePanel === 'vscreen') return 'HVS 虚拟屏方案';
    return '';
  }
}
