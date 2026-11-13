#!/bin/bash
# 一键验证：构建 → 单测 → 截图
set -euo pipefail
cd "$(dirname "$0")/../.."
bash .agent/scripts/build.sh
bash .agent/scripts/test.sh
bash .agent/scripts/shoot.sh "${1:-today}"
echo "VERIFY OK"
