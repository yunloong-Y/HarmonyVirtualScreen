#!/bin/zsh
# HVS CarLauncher 真机一键：构建(带签名) → 安装 → 拉起 → 查看日志
# 前置：DevEco Studio 已用华为账号登录，且已在 Project Structure > Signing Configs
#       为 com.hvs.carlauncher 开启 "Automatically generate signature"（写入 build-profile.json5）

set -e
ROOT="$(cd "$(dirname "$0")" && pwd)"
DEVECO="/Applications/DevEco-Studio.app/Contents"
HDC="$DEVECO/sdk/default/openharmony/toolchains/hdc"
export JAVA_HOME="$DEVECO/jbr/Contents/Home"
export PATH="$DEVECO/tools/hvigor/bin:$DEVECO/tools/ohpm/bin:$PATH"
export DEVECO_SDK_HOME="$DEVECO/sdk"

DEV="${1:-$($HDC list targets 2>/dev/null | head -1)}"
BUNDLE="com.hvs.carlauncher"
HAP="$ROOT/entry/build/default/outputs/default/entry-default-signed.hap"

echo "==> 目标设备: $DEV"
echo "==> 检查签名配置..."
if ! grep -q '"signingConfigs"[[:space:]]*:[[:space:]]*\[' "$ROOT/build-profile.json5"; then
  echo "!! build-profile.json5 还没有 signingConfigs。请先在 DevEco Studio："
  echo "   File > Project Structure > Project > Signing Configs > 勾选 Automatically generate signature"
  echo "   登录华为账号后会自动为 com.hvs.carlauncher 生成调试证书/profile。"
  exit 1
fi
if grep -q '"signingConfigs"[[:space:]]*:[[:space:]]*\[[[:space:]]*\]' "$ROOT/build-profile.json5"; then
  echo "!! signingConfigs 为空，仍需 DevEco 自动签名。"
  exit 1
fi

echo "==> 构建签名 HAP..."
cd "$ROOT"
hvigorw assembleHap --mode module -p product=default -p buildMode=debug --no-daemon 2>&1 | tail -20

if [ ! -f "$HAP" ]; then
  echo "!! 未找到签名 HAP: $HAP"
  ls -la "$ROOT/entry/build/default/outputs/default/"
  exit 1
fi

echo "==> 安装到设备..."
$HDC -t "$DEV" install -r "$HAP"

echo "==> 拉起应用..."
$HDC -t "$DEV" shell aa start -a EntryAbility -b "$BUNDLE"

echo "==> 完成。可用以下命令看日志："
echo "    $HDC -t $DEV shell hilog | grep HVS-CarLauncher"
