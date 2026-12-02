# 问界 M9 车模转换工具

把 Sketchfab 公开 viewer 的 OSGJS 私有格式转换为鸿蒙应用可直接加载的标准 glTF/GLB。

## 背景

问界 M9 模型（Sketchfab by geyges）官方下载 API 需 OAuth，但公开 viewer 页面泄露了：
- `file.binz`（加密网格）
- 132 张 PBR 纹理（`/i/models/{uid}/textures` 公开 API）

## 转换链（已验证）

```
Sketchfab viewer 页面
  → file.binz + per-model key (diter.b) + 前端静态密钥
  → WASM 解密 (Node.js) → file.osgjs + model_file.bin
  → 纯 Python 解码 (osgjs_convert) + 累积 380 个 MatrixTransform 世界矩阵
      （原版转换器忽略矩阵 → 部件散架；本目录脚本修复）
  → 烘焙 -90° X 轴旋转（Z-up → Y-up 朝向校正，实测验证）
  → OBJ + MTL (89 材质带贴图)
  → obj2gltf → 标准 GLB (33MB, 333 mesh)
  → gltf-transform:
      ├─ optimize --compress draco --texture-compress webp → aito_m9.glb (3.8MB, Web 主视图)
      └─ simplify + optimize --texture-compress webp --compress false → aito_m9_native.glb (13.4MB, 原生小窗)
```

## 关键坑

1. **MatrixTransform 有两种表示**：`{"osg.MatrixTransform": {Matrix, Children}}` 和节点自带 `{Name, Matrix, Children}`。必须都处理并累积世界矩阵，否则部件散架。
2. **坐标烘焙**：累积矩阵后车身尺寸正确但仍侧躺，需额外绕 X 轴 -90°（脚本内 `final_fix`）。
3. **材质贴图**：原版 glTF 导出器是简化版（no textures），必须走 OBJ+MTL 路径；MTL 的 `map_Kd` 要按材质名模糊匹配 `base_*tinted*` 贴图。
4. **Draco 兼容性**：鸿蒙原生 Component3D 不支持 Draco，原生小窗必须用标准几何 + WebP 纹理版。

## 依赖

- Python 3.10+（纯标准库 + 下载的 osgjs_convert.py / textures.py）
- Node.js + `npx obj2gltf@3.2.0`
- `npx @gltf-transform/cli@latest`

## 验证

转换后用 Playwright + Chrome WebGL 逐视角渲染，与 Sketchfab 官方缩略图比对：
车身棕色、SUV 形态、4 轮位置、车窗车门均一致（详见项目工作日志）。

> 注：脚本依赖原始下载工具（sketchfab-cli 的 osgjs_convert.py / textures.py）与 WASM 解密器，
> 这些为第三方工具，运行时从对应仓库获取；本目录仅保留本项目原创的矩阵修复与坐标烘焙部分。
