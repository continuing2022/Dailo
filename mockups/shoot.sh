#!/bin/bash
set -e
cd "$(dirname "$0")"
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
for f in today tasks edit stats settings widget-large widget-medium widget-small; do
  "$CHROME" --headless=new --no-sandbox --disable-gpu --disable-breakpad \
    --crash-dumps-dir=/tmp --user-data-dir=/tmp/dailo-chrome3 --hide-scrollbars \
    --force-device-scale-factor=2 --window-size=393,852 \
    --screenshot="$PWD/shots/$f.png" "file://$PWD/html/$f.html" >/dev/null 2>&1
  echo "shot $f"
done
