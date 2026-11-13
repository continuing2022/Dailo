#!/bin/bash
# §14-3 验收：删除/归档/清空后，对应 pending 通知被清掉。
# 用法: bash .agent/scripts/verify-delete-clears-notifications.sh
# 依赖 App 自带的验收钩子（--verify-notification-removal）：
#   用 20 条事项 × 5 时间点的压测数据排满 60 条 → 删一条 / 归档一条 / 清空 → 分阶段 dump。
# 首次运行若通知权限还是「未请求」，需要先在 App 里点一次允许（或跑 UI 测试点掉系统弹窗），
# 否则 pending 恒为 0，脚本会报 FAILED。
set -euo pipefail
cd "$(dirname "$0")/../.."
UDID=DF60D454-BCAB-4208-B7CE-E3E517BF74AE
BUNDLE=com.dailo.app
APP=.agent/DerivedData/Build/Products/Debug-iphonesimulator/Dailo.app

[ -d "$APP" ] || { echo "MISSING APP: $APP (先跑 build.sh)"; exit 1; }
xcrun simctl bootstatus "$UDID" -b >/dev/null
xcrun simctl terminate "$UDID" "$BUNDLE" >/dev/null 2>&1 || true
xcrun simctl install "$UDID" "$APP"
xcrun simctl launch "$UDID" "$BUNDLE" --stress=20x5 --dump-notifications --verify-notification-removal >/dev/null
sleep 30

CONT=$(xcrun simctl get_app_container "$UDID" "$BUNDLE" data)
mkdir -p .agent/shots
cp "$CONT/Documents/notification-acceptance.json" .agent/shots/notification-acceptance.json
python3 - "$CONT/Documents/notification-acceptance.json" <<'PY'
import json, sys
r = json.load(open(sys.argv[1]))
checks = [
    ("删除后该事项 pending 归零", r["deletedTaskBefore"] > 0 and r["deletedTaskAfter"] == 0),
    ("归档后该事项 pending 归零", r["archivedTaskBefore"] > 0 and r["archivedTaskAfter"] == 0),
    ("清空后 pending 归零", r["afterClear"] == 0),
]
ok = all(v for _, v in checks)
print("before=%d 删除后=%d 归档后=%d 清空后=%d" % (r["before"], r["afterDelete"], r["afterArchive"], r["afterClear"]))
for name, passed in checks:
    print(("  PASS  " if passed else "  FAIL  ") + name)
print("DELETE-CLEARS OK" if ok else "DELETE-CLEARS FAILED")
sys.exit(0 if ok else 1)
PY
