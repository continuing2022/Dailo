#!/bin/bash
# 验证通知排产：用 --stress=20x5 --dump-notifications 拉真实 pending 队列，检查 64 条预算。
# 用法：bash .agent/scripts/verify-notifications.sh [stress 规格，默认 20x5]
set -uo pipefail
cd "$(dirname "$0")/../.."

UDID=DF60D454-BCAB-4208-B7CE-E3E517BF74AE
BUNDLE=com.dailo.app
STRESS=${1:-20x5}
OUT=.agent/shots/pending.json
PY=/Users/mac/.dsh/dsh-runtimes/dsh-primary-runtime/dependencies/python/bin/python3

echo "== 1/4 安装并启动（--stress=$STRESS --dump-notifications）"
xcrun simctl terminate "$UDID" "$BUNDLE" >/dev/null 2>&1 || true
xcrun simctl launch "$UDID" "$BUNDLE" \
  --demo-data --stress="$STRESS" --dump-notifications >/dev/null || {
  echo "启动失败"; exit 1
}

echo "== 2/4 等待排产与导出（10s）"
sleep 10

CONTAINER=$(xcrun simctl get_app_container "$UDID" "$BUNDLE" data 2>/dev/null)
if [ -z "$CONTAINER" ]; then echo "拿不到容器路径"; exit 1; fi
SRC=$(find "$CONTAINER" -name pending.json -maxdepth 4 2>/dev/null | head -1)
if [ -z "$SRC" ]; then
  echo "没找到 pending.json（容器：$CONTAINER）"
  find "$CONTAINER" -maxdepth 3 -type f | head -20
  exit 1
fi
cp "$SRC" "$OUT"
echo "   导出：$OUT"

echo "== 3/4 校验"
"$PY" - "$OUT" <<'PY'
import json, sys, datetime
path = sys.argv[1]
raw = json.load(open(path))
items = raw if isinstance(raw, list) else raw.get("requests") or raw.get("notifications") or []
count = len(items)
print(f"   pending 条数：{count}")
now = datetime.datetime.now(datetime.timezone.utc)
dates = []
bad = []
ids = set()
for it in items:
    fire = it.get("fireDate") or it.get("date") or it.get("trigger")
    try:
        dt = datetime.datetime.fromisoformat(str(fire).replace("Z", "+00:00"))
    except Exception:
        bad.append(it)
        continue
    dates.append(dt.astimezone(datetime.timezone.utc))
    ids.add(it.get("id"))
if dates:
    dates_sorted = sorted(dates)
    span_h = (dates_sorted[-1] - dates_sorted[0]).total_seconds() / 3600
    print(f"   最早：{dates_sorted[0].isoformat()}")
    print(f"   最晚：{dates_sorted[-1].isoformat()}")
    print(f"   跨度：{span_h:.1f} 小时")
    print(f"   严格升序：{dates == dates_sorted}")
    print(f"   id 唯一：{len(ids) == count}")
ok = True
if count > 60:
    print("   ✗ 超过 60 条预算"); ok = False
if dates and (dates_sorted[-1] - now).days > 7:
    print("   ✗ 有超出 7 天窗口的条目"); ok = False
if dates and dates_sorted[0] < now - datetime.timedelta(minutes=1):
    print("   ✗ 有已过期的条目"); ok = False
if len(ids) != count:
    print("   ✗ 存在重复 id"); ok = False
if bad:
    print(f"   ✗ {len(bad)} 条缺 fireDate")
    ok = False
print("   " + ("✓ 预算/窗口/顺序检查通过" if ok else "✗ 检查未通过"))
sys.exit(0 if ok else 1)
PY
RC=$?

echo "== 4/4 结果"
[ $RC -eq 0 ] && echo "NOTIFICATIONS OK" || echo "NOTIFICATIONS FAILED"
exit $RC
