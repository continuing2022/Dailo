#!/bin/bash
# 跑单测（模拟器）。成功 exit 0，并打印失败用例。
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
  test > "$OUT" 2>&1
RC=$?
set -e
if [ $RC -ne 0 ]; then
  echo "TEST FAILED (exit $RC)"
  grep -E "error:|failed|XCTAssert" "$OUT" | head -40 || true
  echo "--- tail ---"
  tail -40 "$OUT"
  exit $RC
fi
echo "TEST OK"
grep -E "Test Suite '.*' passed|Executed [0-9]+ test" "$OUT" | tail -5 || true
