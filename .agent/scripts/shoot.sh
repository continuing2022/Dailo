#!/bin/bash
# 装到模拟器、启动、截图到 .agent/shots/<name>.png
# 用法: shoot.sh <name> [额外 launch 参数...]
#   KEEP_DATA=1  保留上次安装的数据（默认每次重装，保证 demo 数据是新的）
set -euo pipefail
cd "$(dirname "$0")/../.."
NAME="${1:-today}"
shift || true
UDID=DF60D454-BCAB-4208-B7CE-E3E517BF74AE
BUNDLE=com.dailo.app
APP=.agent/DerivedData/Build/Products/Debug-iphonesimulator/Dailo.app

[ -d "$APP" ] || { echo "MISSING APP: $APP (先跑 build.sh)"; exit 1; }

xcrun simctl bootstatus "$UDID" -b >/dev/null
if [ "${KEEP_DATA:-0}" != "1" ]; then
  xcrun simctl uninstall "$UDID" "$BUNDLE" >/dev/null 2>&1 || true
fi
xcrun simctl install "$UDID" "$APP"
xcrun simctl launch --terminate-running-process "$UDID" "$BUNDLE" --demo-data "$@" >/dev/null
sleep 3
mkdir -p .agent/shots
xcrun simctl io "$UDID" screenshot ".agent/shots/$NAME.png" >/dev/null 2>&1
echo "SHOT: .agent/shots/$NAME.png"
