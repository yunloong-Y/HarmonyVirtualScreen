# HarmonyVirtualScreen（HVS）

> 面向 **HarmonyOS NEXT / OpenHarmony** 的虚拟屏投屏方案开源项目。
> 从「鸿蒙版 CarLauncher」双屏场景出发，做一套**可交互、可观测、可落地**的虚拟屏链路：
> `创建虚拟屏 → 投放窗口 → 画面采集 → 硬件编码 → 传输 → 解码显示 → 输入回传`。

---

## 📸 先看效果（真机实拍）

项目内含一个可在鸿蒙手机上直接跑起来的 **问界 M9 风格 CarLauncher**，以下均为真机 / 浏览器实拍：

| 真机桌面 · M9 雪山壁纸 | 虚拟屏创建后的应用场景界面 |
|:---:|:---:|
| ![M9 风格 CarLauncher 真机桌面](docs/screenshots/m9-launcher-desktop.jpg) | ![虚拟屏应用场景界面](docs/screenshots/vscreen-scenarios-preview.png) |

> 桌面还原问界 M9 真实车机设计语言：**紫蓝雪山湖泊壁纸 + 顶部状态栏 + 4 张半透明卡片 + 彩色 Dock + 空调控制栏**。
> 点 Dock「虚拟屏」进入应用场景界面，可看到**虚拟屏创建之后到底投了什么、给谁用、怎么用**——这是本项目区别于普通投屏 demo 的核心。

---

## 0. 一句话结论（先说重点）

**纯血鸿蒙（HarmonyOS NEXT）已经具备「创建虚拟屏 + 让应用显示到虚拟屏 + 指定屏采集硬编码」的官方能力**，
但完整投屏闭环的**后半段（输入注入 + 后台长稳）仍是普通三方应用跨不过的坎**。

| 环节 | 官方 / 开源能力 | 结论 |
|---|---|---|
| 创建虚拟屏 | `display.createVirtualScreen()`（API 16+）+ ACL 权限 `ACCESS_VIRTUAL_SCREEN` | ✅ 官方公开 API |
| 窗口投放到虚拟屏 | `setVirtualScreenSurface()` + `WindowProperties.displayId`；模拟器支持 Car 多屏 / HiCar | ✅ 可行（部分需系统侧） |
| 指定屏采集 + 硬编码 | `AVScreenCapture` + `OH_CAPTURE_SPECIFIED_SCREEN` + `displayId`，H264/H265 | ✅ 官方公开 API |
| 触控 / 按键回传 | 无公开三方 API；需 `uinput` / `UHID` / 系统输入接口（root 或系统签名） | ⚠️ **最大卡点** |
| 后台 / 锁屏长稳 | 长时任务 + 隐私授权弹窗；API22 熄屏 / 免弹窗权限 | ⚠️ 受隐私策略约束 |

**因此本项目采用「双轨策略」**：

- **Track A（可落地 / 无 root）**：应用级远程 UI——只投自己的车机界面，业务协议 + 车机端原生渲染，隐私边界清晰，**CarLauncher 默认跑这条，任何 NEXT 手机可装**。
- **Track B（完整 / 需 root 或系统签名）**：系统级虚拟屏——真 `createVirtualScreen` + 采集编码 + 输入注入，作为进阶目标，代码里用可插拔适配器预留了注入点。

---

## 1. 项目背景与定位

微信公众号文章《纯血鸿蒙能做虚拟屏幕投屏吗？》（比丢小淘气，2026-05-18）提出核心问题：
能否在 HarmonyOS NEXT 上复刻 Android `VirtualDisplay` 的车机投屏路线。文章判断：

- 创建虚拟屏 + 第三方应用显示到虚拟屏 —— **已具备基础**；
- 事件注入 + 虚拟屏内容采集 —— **留待验证**；
- 不建议一上来承诺「纯血鸿蒙版 Android VirtualDisplay」，应先验证 ACL 权限，再验证采集 / 编码 / 输入。

本项目把这个判断**工程化**：搭一套分层架构，把每一环做成可插拔模块 + 可观测探针（probe），
让「手上有多台鸿蒙设备」的开发者能快速逐环验证，最终拼出完整方案。

**设计原点：从鸿蒙版 CarLauncher 演进。** 车机本就是多屏形态（官方模拟器 26.0.0 起支持 Car 多屏：主屏 100 / 副屏 101；26.0.1 起 Phone 模拟器支持 HiCar 投屏）。HVS 把 CarLauncher 的桌面 / 卡片 / 应用抽象为可被投送到虚拟屏的内容源。

### 为什么要做这个（真实痛点）

多数投屏 demo 只能让你「点一个启动按钮、看一行状态文字」，**创建之后看不到应用场景**——不知道投了什么、给谁用、怎么用。
HVS 专门补上这一层：虚拟屏创建后有完整的**应用场景界面**（实时画布 + 6 环链路 + 6 大场景 + 触控回传），把技术链路翻译成真实用车场景。

---

## 2. 🖼️ 界面图集

### 2.1 CarLauncher 桌面（问界 M9 风格）

![M9 真机桌面](docs/screenshots/m9-launcher-desktop.jpg)

- **壁纸**：真实 M9 中控桌面同款紫蓝雪山湖泊（雪山夕照主峰 + 湖面倒影），从 3000×2000 座舱实拍精确裁出屏幕纯壁纸区，处理成 2560×1080。
- **顶部状态栏**：小艺在线 / 21°、时间、蓝牙 / WiFi / 4G / 车速。
- **桌面卡片**：导航解码、天气、音乐、虚拟屏 4 张半透明卡片。
- **Dock**：应用、设置、Petal Maps、音乐、蓝牙音乐、畅连、提醒 + 3D 车模 / 虚拟屏入口（彩色圆角图标）。
- **空调栏**：AUTO / 左右 17.5° / 风速 / 座椅加热 / 音量。

参考实拍（用于还原设计语言）：

| 老款 M9 星环桌面实拍 | 新款 M9 雪山桌面实拍（本壁纸来源） | 三联屏分工 |
|:---:|:---:|:---:|
| ![老款M9星环桌面](docs/references/screen4_zoom.png) | ![新款M9雪山实拍](docs/references/m9-snow-desk-realshot.jpg) | ![M9三联屏](docs/references/screen5_zoom.png) |

> 备选壁纸素材：HarmonyOS 官方 4K 星环壁纸（已去水印）见 [`docs/references/harmonyos-ring-watermark-removed.png`](docs/references/harmonyos-ring-watermark-removed.png)。

### 2.2 虚拟屏应用场景界面（可交互预览）

![虚拟屏应用场景](docs/screenshots/vscreen-scenarios-preview.png)

> 想直接点着玩？打开 [`docs/vscreen-scenarios-preview.html`](docs/vscreen-scenarios-preview.html) 高保真交互预览：可切换 6 大场景、启动 / 停止虚拟屏，与 ArkTS 版 1:1 对应。

界面分四块：

| 区域 | 内容 |
|---|---|
| ① 实时投屏画布 | 虚拟屏里正在显示的车机画面，按当前场景高亮对应区域 |
| ② 投屏 6 环链路 | 创建 → 投放 → 采集 → 传输 → 解码 → 输入，实时点亮状态 |
| ③ 六大应用场景 | **点击切换**即高亮画布对应区，显示「这个场景怎么用虚拟屏」的说明与链路 |
| ④ 触控回传 | 点画布打开 HmiScreen，点车机控件演示输入注入命中 |

**六大应用场景**：

| 场景 | 投屏方向 | 用到的虚拟屏能力 |
|---|---|---|
| ➤ 导航投屏 | 手机 → 中控大屏 | `createVirtualScreen` → `AVScreenCapture` → 车机解码 |
| ♫ 影音娱乐 | 手机 → 中控 + 后排 | `setVirtualScreenSurface` → StreamSender → 多屏渲染 |
| ⇄ 应用流转 | 手机应用接续到车机 | 业务协议序列化 → 状态同步 → 车机原生渲染 |
| ▣ 多屏协同 | 手机输入 + 车机显示 | `displayId` 映射 → uinput/UHID → 输入回传 |
| ▶ 后排娱乐 | 投屏到后排头枕屏 | 多路虚拟屏 → 独立 surface → 分屏投送 |
| ▤ 大屏办公 | 停车场景投屏 | H264 编码 → UDP/TCP → 车机 FFmpeg/AVPlayer |

### 2.3 3D 车辆控制台

CarLauncher 内置可交互 **问界 M9（2026）写实车模**控制台（车辆控制 / ADAS 辅助驾驶双模式）。车模来自 Sketchfab，经完整转换链转为标准 glTF 运行时版本，支持 WebGL / Three.js 与 ArkUI 原生 Component3D 双引擎渲染，可切换车身颜色、车灯、车门、5 种视角，并演示 ADAS 环境感知。细节见 [`carlauncher/README.md`](carlauncher/README.md)。

### 2.4 架构总览

![HVS 投屏链路架构图](diagrams/architecture.svg)

```
┌───────────────────── 主设备（手机 / 645 屏） ─────────────────────┐
│  ├─ VirtualScreenManager  创建/销毁虚拟屏，绑定 surfaceId           │
│  ├─ WindowRouter          把指定 Ability/窗口投到 displayId         │
│  ├─ ScreenCapture         AVScreenCapture 按 displayId 采集码流     │
│  ├─ VideoEncoder          H264/H265 硬编码（AVCodec）               │
│  └─ StreamSender          TCP/UDP/HDC 推流 + 会话令牌               │
└──────────────────────────────┬──────────────────────────────────────┘
               视频流 / 控制流（可走 WiFi / USB / hdc）
┌──────────────────────────────▼──────────────────────────────────────┐
│  显示端（车机屏 / 大屏 / PC 模拟器）                                 │
│  ├─ StreamReceiver  解包、时间戳、关键帧                            │
│  ├─ Decoder         FFmpeg/AVPlayer 解码渲染                        │
│  └─ InputCapture    触控/按键/旋钮采集 → 回传协议                    │
└──────────────────────────────┬──────────────────────────────────────┘
                               │ 输入回传
┌──────────────────────────────▼──────────────────────────────────────┐
│  主设备 InputInjector（需 root：uinput/UHID；或系统签名输入接口）      │
│  坐标映射：车机坐标 → 虚拟屏坐标 → displayId 定向分发                 │
└──────────────────────────────────────────────────────────────────────┘
```

---

## 3. 🚗 可运行案例工程：[`carlauncher/`](carlauncher/README.md)

一个**能在鸿蒙手机上直接跑起来**的车机桌面案例，把本方案做成可交互演示：横屏 CarLauncher，含 **ADAS / 听歌 / 导航解码 / Dock 栏 / 负一屏 / 天气组件**，并把投屏 6 环链路 + 虚拟屏应用场景实时可视化。

- 默认跑 Track A（应用级，无需 root / 权限，任何 NEXT 手机可安装）
- 取得 ACL 权限后可注入适配器升级到 Track B（真 `createVirtualScreen`）
- 详见 [`carlauncher/README.md`](carlauncher/README.md)

### 投屏 6 环链路（每环可观测）

| 环 | API / 技术 |
|---|---|
| 1 创建虚拟屏 | `createVirtualScreen()` / 应用内逻辑屏 |
| 2 窗口投放 | `setVirtualScreenSurface()` |
| 3 采集编码 | `AVScreenCapture`（H264/H265） |
| 4 传输 | UDP/TCP/HDC |
| 5 解码显示 | FFmpeg/AVPlayer |
| 6 输入回传 | uinput/UHID 或业务协议 |

---

## 4. 关键开源参考（详细见 [`调研报告.html`](调研报告.html)）

| 仓库 | 价值 |
|---|---|
| `YouChenJun/scrcpy-harmony` | **最直接参考**。基于 scrcpy v5.0.1，`--new-display=WxH --start-app=pkg` 独立虚拟屏；agent/root 双后端；hdc 端口转发；虚拟屏生命周期管理 |
| `Genymobile/scrcpy` | 上游协议、FFmpeg/SDL、控制协议 |
| `jiawei89/scrcpy-harmonyos-server` | ArkTS 重写 scrcpy server；记录 API 12 无 `inputEventClient`、无法注入输入 |
| `guoxiucai/ohos-scrcpy-app`（鸿镜） | Flutter 客户端 + hdc fport + 触控注入 |
| `PoseidonMRT/ScreenCast` | Qt6 跨平台投屏，支持 OpenHarmony |
| `openharmony/docs` | 官方 display API、AVScreenCapture 文档 |

> GitHub 上没有现成的「鸿蒙虚拟屏 CarLauncher 投屏」完整开源项目——这正是本项目的空位。

---

## 5. 快速开始

```bash
# 环境：DevEco Studio 5.x/6.x + HarmonyOS SDK（API 12+；验证虚拟屏建议 API 16+，即 5.0.5(16)）
# 1. 克隆并用 DevEco Studio 打开 carlauncher/ 目录
git clone https://github.com/yunloong-Y/HarmonyVirtualScreen.git

# 2. 首次构建：DevEco Studio 里 File > Project Structure > Signing Configs 勾选 Auto Sign In
#    （本仓库 build-profile.json5 的签名配置已脱敏，不含开发者本机证书）
# 3. 连接鸿蒙手机（开发者模式 + USB 调试）或启动横屏模拟器
# 4. 点 Run 安装 entry，应用自动横屏全屏启动

# 5. 验证：点桌面 Dock「虚拟屏」进入应用场景界面
#    - Track A：6 环链路依次点亮，画布从 IDLE 变 LIVE
#    - Track B（需 ACL）：注入真实适配器后显示 Track B 状态和真实 screenId
```

**从 Track A 升级到 Track B（系统级真虚拟屏）**：

1. `module.json5` 加 `ohos.permission.ACCESS_VIRTUAL_SCREEN`（需 ACL 白名单授权）。
2. `build-profile.json5` 的 `compatibleSdkVersion` 提到 ≥ `5.0.5(16)`。
3. `RealSystemVScreenAdapter.ets.template` 改名为 `.ets`。
4. `EntryAbility.onCreate()` 注入 `VirtualScreenManager.getInstance().setSystemAdapter(new RealSystemVScreenAdapter())`。

> 关键权限线索：`ACCESS_VIRTUAL_SCREEN`、`CUSTOM_SCREEN_RECORDING`（API22+ 免隐私弹窗）、`TIMEOUT_SCREENOFF_DISABLE_LOCK`（2in1 熄屏保持）、`ACCESS_CAR_DISTRIBUTED_ENGINE`。

---

## 6. 📁 目录结构

```
HarmonyVirtualScreen/
├── README.md                      # 本文件（图文总览）
├── 调研报告.html                   # 完整调研：文章拆解 + 能力核对 + 官方 API + 落地状态
├── LICENSE                        # Apache-2.0
├── diagrams/
│   └── architecture.svg           # 投屏链路架构图
├── docs/
│   ├── screenshots/               # ★ 真机 / 浏览器实拍截图
│   │   ├── m9-launcher-desktop.jpg
│   │   └── vscreen-scenarios-preview.png
│   ├── references/                # ★ M9 桌面参考实拍 + 壁纸素材
│   │   ├── m9-snow-desk-realshot.jpg
│   │   ├── screen4_zoom.png / screen5_zoom.png
│   │   ├── img4.jpg / img5.jpg / contact*.jpg
│   │   └── harmonyos-ring-watermark-removed.png
│   └── vscreen-scenarios-preview.html  # ★ 虚拟屏应用场景可交互预览
├── entry/src/main/                # 方案骨架源码（虚拟屏管理 + 输入协议 + C++ 采集）
│   ├── ets/virtualscreen/VirtualScreenManager.ets
│   ├── ets/input/InputProtocol.ets
│   └── cpp/                       # AVScreenCapture 采集编码 + NAPI
└── carlauncher/                   # ★ 可运行案例工程（详见其 README）
    ├── entry/src/main/ets/
    │   ├── pages/Index.ets        # M9 风格桌面主页面
    │   ├── components/
    │   │   ├── VScreenScenarios.ets  # ★ 虚拟屏应用场景界面
    │   │   ├── VScreenPipeline.ets   # ★ 6 环链路
    │   │   ├── VScreenCanvas.ets     # ★ 虚拟屏画布
    │   │   └── vehicle/              # 导航/ADAS/音乐/天气/Dock/负一屏/3D
    │   └── virtualscreen/            # ★ 双轨虚拟屏核心
    └── entry/src/main/resources/rawfile/
        ├── wallpaper/m9_desktop.png  # M9 雪山壁纸
        ├── hmi/car_hmi_dashboard.png # 投屏画布素材
        └── models/aito_m9*.glb       # 问界 M9 车模
```

---

## 7. 落地路线图

| 阶段 | 目标 | 状态 |
|---|---|---|
| 0 权限摸底 | 验证 `ACCESS_VIRTUAL_SCREEN` ACL 能否拿到 | 待验证 |
| 1 Track A MVP | 无 root 先跑通体验（应用级远程 UI） | ✅ CarLauncher 已实现 |
| 2 虚拟屏创建验证 | `createVirtualScreen` 在真机返回 screenId | 适配器模板已就绪 |
| 3 采集编码传输 | `AVScreenCapture` 按 displayId 采集 + H264 推流 | C++ 骨架已就绪 |
| 4 输入闭环 | uinput/UHID 坐标映射回传 | ⚠️ 需 root/系统签名 |
| 5 CarLauncher 整合开源 | 桌面 + 6 环链路 + 应用场景完整演示 | ✅ 已实现 |

---

## 8. 第三方资源与许可

| 资源 | 来源 | 许可 |
|---|---|---|
| 问界 M9 车模 `aito_m9*.glb` | Sketchfab「AITO M9 (2026)」by **geyges** | Free Standard（可商用、需署名、不可再分发源文件） |
| `three.min.js` / `GLTFLoader.js` / `DRACOLoader.js` / `draco/*` | three.js r128 / Draco | MIT / Apache-2.0 |
| M9 桌面参考实拍 / HarmonyOS 星环壁纸 | 易车 / 太平洋 / 花粉俱乐部 | 仅作设计参考，版权归原作者 |

**车模署名**：AITO M9 (2026) 3D model by geyges（Sketchfab，Free Standard License），地址 `https://sketchfab.com/3d-models/aito-m9-2026-c53a55e1b6da43c2b8506753ad3803d8`。本项目内为原创转换派生的运行时 GLB，供开源案例演示使用；商用分发前请自行确认许可条款。

---

## 9. 合规声明

本项目 Apache-2.0 开源。仅限**自有 / 授权设备**的学习与研发验证。屏幕采集、输入注入涉及隐私与系统安全，请遵守 HarmonyOS 权限与隐私政策，**不得用于窃取他人信息或绕过系统安全边界**。

> 本仓库已脱敏：不含开发者本机签名证书 / 密码、`token`、`.env` 等私密信息。如需真机编译，请在 DevEco Studio 里重新自动签名。
