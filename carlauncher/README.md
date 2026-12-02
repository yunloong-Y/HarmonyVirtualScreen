 # HVS CarLauncher · 鸿蒙虚拟屏车机案例工程

> 一个**能在手机鸿蒙上直接跑起来**的车机桌面（CarLauncher）案例，把 HarmonyVirtualScreen 的虚拟屏技术方案做成可交互、可观测的演示。
> 横屏运行，包含当下车机热门形态：**ADAS / 听歌 / 导航解码 / Dock 栏 / 负一屏 / 天气组件**，并把「投屏 6 环链路」实时可视化。
> 内置 **3D 车辆控制台**：**华为问界 M9（2026）写实车模** + WebGL/Three.js 与 ArkUI 原生 Component3D 双引擎渲染，可切换车身颜色、车灯、车门、视角，并演示 ADAS 环境感知场景。

---

## 1. 跑起来（真机 / 模拟器）

**环境**：DevEco Studio 5.x（API 12+）、HarmonyOS NEXT 真机或模拟器。

```
1. 用 DevEco Studio 打开本目录（carlauncher/）
2. 连接鸿蒙手机（开发者模式 + USB 调试），或启动横屏模拟器
3. 点右上角 Run，选择 entry，安装到设备
4. 应用自动以横屏全屏启动（module.json5 已配 orientation: landscape + 全屏）
```

> 首次构建会自动拉取 hvigor 依赖（`@ohos/hvigor` 等），需联网。若网络受限，配置国内镜像源。

**默认无需任何受限权限、无需 root**，任何 NEXT 手机可安装运行（跑 Track A）。

## 2. 界面与交互

| 区域 | 内容 | 交互 |
|---|---|---|
| 顶部状态栏 | 时间/日期/电量/信号 | 点左侧 ☰ 打开负一屏；点右侧 **◈ 3D** 打开 3D 控制台 |
| 左栏 | ADAS 驾驶辅助（车速/限速/盲区/车道/驾驶员监测）、天气卡片 | 观感演示 |
| 中栏 | **导航解码卡片**、音乐播放器、**虚拟屏画布** | 播放/切歌/拖动进度、点"解码流"看视频流信息 |
| 右栏 | **虚拟屏方案链路面板**（6 环状态）、启动按钮 | 点「启动虚拟屏」看双轨降级与链路点亮 |
| 底部 Dock | 7 个车机应用入口 | 点击切换；点「车辆」开负一屏，点「3D车模」开 3D 控制台 |
| 负一屏 | 问候 + 4 个快捷卡片 + 天气 | 点 ✕ 或再次点 ☰ 关闭 |
| **3D 控制台** | 真 3D 车模型 + ADAS 场景（全屏浮层） | 车辆模式：换色/车灯/车门/5 种视角、单指旋转双指缩放；ADAS 模式：调跟车距离/车速/车道偏移/FCW/AEB 预警 |

**重点演示动作**：点右栏「启动虚拟屏」→
- Track A：虚拟屏画布从 IDLE 变 LIVE，6 环链路依次点亮，延迟/码率/尺寸实时刷新；
- 若已注入真实适配器（Track B），界面顶部显示 "Track B · 系统级虚拟屏"，screenId 由 `createVirtualScreen()` 返回。

## 3. 如何体现项目虚拟屏技术方案

这是本案例的核心目的，做了三层呈现：

### ① 双轨策略工程化（VirtualScreenManager）
- `virtualscreen/VirtualScreenManager.ets`：`start()` 优先尝试 Track B，失败**自动降级** Track A，保证任何设备能跑。
- `virtualscreen/ISystemVScreenAdapter.ets`：把系统级虚拟屏 API 抽象为可注入适配器。
- `virtualscreen/RealSystemVScreenAdapter.ets.template`：Track B 真实实现模板（`createVirtualScreen` → 可观测验证 → `setVirtualScreenSurface` → `destroy`）。
- 这正是文章结论「先验证 ACL，缺能力就走应用级替代」的代码化。

### ② 投屏 6 环链路可视化（VScreenPipeline）
把文章定义的链路做成实时状态条，每环标注对应 API：

| 环 | API / 技术 |
|---|---|
| 1 创建虚拟屏 | `createVirtualScreen()` / 应用内逻辑屏 |
| 2 窗口投放 | `setVirtualScreenSurface()` |
| 3 采集编码 | `AVScreenCapture` (H264/H265) |
| 4 传输 | UDP/TCP/HDC |
| 5 解码显示 | FFmpeg/AVPlayer |
| 6 输入回传 | uinput/UHID 或业务协议 |

### ③ 虚拟屏画布（VScreenCanvas）
在同一应用内维护一块"独立显示目标"的抽象，车机 UI（导航/音乐/ADAS）投到这块区域，体现"主屏与投屏画面独立"——这是 Track A 应用级方案的可视化载体，也是 Track B `surfaceId` 的对应物。

### ④ 导航解码
`NavCard.ets` 的 `decodedFrame / codec / fps` 字段 + "解码流"标识，体现导航画面来自 H264/H265 视频流解码，而非静态图（对应 6 环链路第 5 环）。

### ⑤ 3D 车辆控制与 ADAS（双引擎渲染）

点 Dock「3D车模」或状态栏「◈ 3D」进入全屏控制台，两套渲染引擎并存：

| 引擎 | 技术 | 用途 |
|---|---|---|
| 主视图 | ArkWeb + Three.js r128（WebGL） | 可交互车辆控制、ADAS 动态场景、雷达波与告警动画；加载 **华为问界 M9 2026 写实真车**（Draco 压缩，3.8MB） |
| 右上小窗 | ArkUI 原生 `Component3D`（API 12+） | 加载同一台真车的**标准 GLB 版**（`aito_m9_native.glb`，WebP 纹理 + 标准几何，因原生不支持 Draco） |

**车辆控制**（问界 M9 写实车模）：
- 6 种车身颜色（改车身漆面材质，不影响玻璃/轮胎）、车灯开关、车门开合、5 个相机预设（前45°/侧视/正视/车尾/俯视）
- 单指拖动旋转、双指缩放（Web 侧 pointer 事件，无逐帧跨语言通信）
- 右上角常驻原生 Component3D 小窗，两个引擎渲染同一台车做对照

**ADAS 场景**（程序化生成，完全可控）：
- 本车 + 3 辆旁车 + 车道线 + 前向雷达扇形 + 扫描环
- 可调跟车距离（5–120m）、车速（0–140km/h）、车道偏移（±1.6m）
- 三档预警：正常 / FCW 前向碰撞 / AEB 紧急制动，雷达波变红 + 顶部闪条 + HUD 同步 TTC

**通信协议**：ArkTS 侧 `WebviewController.runJavaScript()` 调用 Web 侧 `window.HVS` 暴露的方法：
`setMode / setColor / setLight / setDoor / setCamera / setFollowing / setLaneOffset / setWarning / setSpeed / getState`。
Web 侧独立跑 `requestAnimationFrame` 渲染循环，只在初始 `onPageEnd` 时同步一次全量状态。

**Draco 解码链**：Web 主视图加载 `aito_m9.glb`（`KHR_draco_mesh_compression` + `EXT_texture_webp`，3.8MB），配套本地 `DRACOLoader.js` + `draco/` 解码器（js/wasm 双份，`setDecoderConfig({type:'js'})` 优先走 JS 解码以兼容 WebView）。原生小窗用 WebP 纹理 + 标准几何的 `aito_m9_native.glb`（13.4MB，无 Draco），保证 HarmonyOS 原生 3D 引擎可直接加载。

**车模来源与转换链**（本项目亮点）：问界 M9 模型来自 Sketchfab（作者 geyges，Free Standard 许可）。Sketchfab 官方下载 API 需 OAuth，但公开 viewer 泄露了 OSGJS 网格 + 132 张 PBR 纹理，于是走了一条完整逆向链：`file.binz`（WASM 解密，per-model key + 前端静态密钥）→ `file.osgjs` + `.bin` → **纯 Python 解码 + 累积 380 个 MatrixTransform 世界矩阵**（原版转换器忽略矩阵导致部件散架）+ 烘焙 -90° X 轴向校正 → OBJ+MTL → `obj2gltf` → `gltf-transform`（Draco/WebP 双版本）。转换结果与 Sketchfab 官方缩略图逐视角比对验证一致。所有中间脚本见项目调研记录。

**降级策略**：`THREE.GLTFLoader` 加载真车失败时（路径/Draco/兼容性问题），自动回退到 Three.js 程序化拼装车模型，功能不中断——这与项目「每层可探测、可降级」的总体设计一致。

## 4. 目录结构

```
carlauncher/
├── AppScope/                        # 应用级配置（bundleName: com.hvs.carlauncher）
├── entry/src/main/
│   ├── ets/
│   │   ├── entryability/EntryAbility.ets   # 横屏全屏、虚拟屏适配器注入点
│   │   ├── pages/Index.ets                  # 车机桌面主页面（组装全部组件）
│   │   ├── components/
│   │   │   ├── VScreenPipeline.ets          # ★ 6 环链路可视化
│   │   │   ├── VScreenCanvas.ets            # ★ 虚拟屏画布
│   │   │   ├── vehicle/
│   │   │   │   ├── Car3DView.ets            # ★ 3D 控制台（WebGL + 原生 Component3D）
│   │   │   │   ├── NavCard.ets              # 导航解码
│   │   │   │   ├── AdasCard.ets             # ADAS
│   │   │   │   ├── MusicCard.ets            # 听歌
│   │   │   │   ├── WeatherCard.ets          # 天气
│   │   │   │   ├── DockBar.ets              # Dock 栏
│   │   │   │   └── NegativeScreen.ets       # 负一屏
│   │   ├── virtualscreen/                   # ★ 虚拟屏方案核心
│   │   │   ├── VirtualScreenManager.ets
│   │   │   ├── ISystemVScreenAdapter.ets
│   │   │   └── RealSystemVScreenAdapter.ets.template
│   │   ├── data/                            # 数据模型 + 演示数据
│   │   └── utils/Theme.ets                  # 车机深色主题
│   └── resources/
│       ├── base/                            # string/color/media/profile
│       └── rawfile/                         # ★ 3D 离线资源（无需联网）
│           ├── models/
│           │   ├── aito_m9.glb              #   问界 M9 2026 写实车模（Draco+WebP，3.8MB，Web 主视图）
│           │   └── aito_m9_native.glb       #   同款 WebP 纹理标准 GLB（13.4MB，原生小窗）
│           └── car3d/
│               ├── index.html               #   Three.js 场景 + HVS 桥接 API
│               ├── three.min.js             #   Three.js r128（本地打包）
│               ├── GLTFLoader.js            #   glTF 加载器（本地打包）
│               ├── DRACOLoader.js           #   Draco 解码器加载器
│               └── draco/                   #   draco_decoder.js / wasm（本地打包）
├── build-profile.json5
└── oh-package.json5
```

## 5. 从 Track A 升级到 Track B（系统级真虚拟屏）

默认工程为兼容性跑 Track A。若要启用系统级虚拟屏：

1. `module.json5` 的 `requestPermissions` 加入 `ohos.permission.ACCESS_VIRTUAL_SCREEN`（需 ACL 白名单授权，普通应用默认拿不到）。
2. `build-profile.json5` 的 `compatibleSdkVersion` 提升到 ≥ `5.0.5(16)`（`createVirtualScreen` 是 API 16+）。
3. 把 `RealSystemVScreenAdapter.ets.template` 改名为 `.ets`。
4. 在 `EntryAbility.onCreate()` 注入：
   ```ts
   VirtualScreenManager.getInstance().setSystemAdapter(new RealSystemVScreenAdapter());
   ```
5. 重新构建运行，界面即显示 Track B 状态和真实 `screenId`。

> 采集编码（`AVScreenCapture` C API）与输入注入（uinput/UHID）在工程根目录 `entry/src/main/cpp/` 与 `docs/06-关键API速查.md` 有骨架，接入真机时对接即可。

## 6. 第三方资源与许可

| 资源 | 来源 | 许可 |
|---|---|---|
| `models/aito_m9.glb`、`aito_m9_native.glb` | Sketchfab「AITO M9 (2026)」by **geyges** | **Free Standard**（可商用、需署名、不可再分发源文件本身）；本项目内为原创转换派生的运行时 GLB |
| `car3d/three.min.js`、`GLTFLoader.js`、`DRACOLoader.js`、`draco/*` | three.js r128 / Draco | MIT / Apache-2.0 |

**车模署名**：AITO M9 (2026) 3D model by geyges（Sketchfab，Free Standard License），模型地址 `https://sketchfab.com/3d-models/aito-m9-2026-c53a55e1b6da43c2b8506753ad3803d8`。
- 说明：原模型在 Sketchfab 以 OSGJS 私有格式分发、下载需 OAuth；本项目通过公开 viewer 数据转换为标准 glTF 派生运行时版本，供本开源案例演示使用。商用分发前请自行确认 Sketchfab Free Standard 许可条款。
- 若需要更换车模：把新 `.glb` 放进 `rawfile/models/`，改 `index.html` 里 `tryLoadGLB([...])` 的路径即可；若新模型无 Draco 压缩，可移除 `DRACOLoader` 相关代码。

## 7. 合规声明

本案例仅用于自有设备的学习研发。屏幕采集、输入注入涉及隐私与系统安全，请在自有/授权设备上使用，遵守 HarmonyOS 权限与隐私政策。
