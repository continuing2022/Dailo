#!/bin/bash
# 构建 app（模拟器，免签名）。成功 exit 0。
set -euo pipefail
cd "$(dirname "$0")/../.."
UDID=DF60D454-BCAB-4208-B7CE-E3E517BF74AE
OUT=$(mktemp)
trap 'rm -f "$OUT"' EXIT
set +e
xcodebuild -project Dailo.xcodeproj -scheme Dailo \
  -destination "platform=iOS Simulator,id=$UDID" \
  -derivedDataPath .agent/DerivedData \
  -quiet \
  CODE_SIGNING_ALLOWED=NO \
  build > "$OUT" 2>&1
RC=$?
set -e
if [ $RC -ne 0 ]; then
  echo "BUILD FAILED (exit $RC)"
  grep -E "error:|warning:" "$OUT" | head -40 || true
  echo "--- tail ---"
  tail -40 "$OUT"
  exit $RC
fi
echo "BUILD OK"
grep -E "warning:" "$OUT" | head -20 || true
