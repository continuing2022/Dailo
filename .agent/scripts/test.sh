#!/bin/bash
# 跑单测（模拟器）。成功 exit 0，并打印执行用例数。
# 注意：需要伪终端，必须在无沙箱环境下运行（DSH 内用 sandbox_permissions=danger-full-access）。
set -euo pipefail
cd "$(dirname "$0")/../.."
UDID=DF60D454-BCAB-4208-B7CE-E3E517BF74AE
STAMP=$(date +%Y%m%d-%H%M%S)
LOG=".agent/logs/test-$STAMP.log"
mkdir -p .agent/logs
set +e
xcodebuild -project Dailo.xcodeproj -scheme Dailo \
  -destination "platform=iOS Simulator,id=$UDID" \
  -derivedDataPath .agent/DerivedData \
  CODE_SIGNING_ALLOWED=NO \
  test > "$LOG" 2>&1
RC=$?
set -e
if [ $RC -ne 0 ]; then
  echo "TEST FAILED (exit $RC) — 日志 $LOG"
  grep -E "error:|failed|XCTAssert|Testing failed" "$LOG" | head -40 || true
  exit $RC
fi
UNIT=$(grep -E "Test Suite 'DailoTests.xctest' passed" -A2 "$LOG" | grep -oE "Executed [0-9]+ test" | grep -oE "[0-9]+" | head -1 || true)
UI=$(grep -E "Test Suite 'DailoUITests.xctest' passed" -A2 "$LOG" | grep -oE "Executed [0-9]+ test" | grep -oE "[0-9]+" | head -1 || true)
FAILS=$(grep -cE "Test Case .* failed" "$LOG" || true)
echo "TEST OK — 单元 ${UNIT:-0} 个 + UI ${UI:-0} 个 = $(( ${UNIT:-0} + ${UI:-0} )) 个用例，失败 $FAILS"
