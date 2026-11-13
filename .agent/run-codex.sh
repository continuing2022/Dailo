#!/bin/bash
# 用 codex 非交互模式干活的统一入口。
# 用法: .agent/run-codex.sh <run-name> <prompt-file> [额外的 codex 参数...]
# 环境变量: CODEX_MODEL（默认 gpt-6.1-sol）, CODEX_EFFORT（默认 high）,
#           CODEX_BIN（默认：gpt-6.1-sol 用 ChatGPT.app 自带的新版 codex CLI，其余用 PATH 里的 codex）
set -uo pipefail

CODEX_MODEL="${CODEX_MODEL:-gpt-6.1-sol}"
CODEX_EFFORT="${CODEX_EFFORT:-high}"

# codex-cli 0.150.1 不支持 gpt-6.1-sol（model_not_found）；ChatGPT.app 自带的
# 0.167 CLI 支持且与同一 ChatGPT 账号兼容。gpt-6.1-sol 必须锁定该 CLI，否则会
# 回落到 PATH 里的旧版并在启动时报 model_not_found，所以这里缺失时直接失败。
APP_CODEX="/Applications/ChatGPT.app/Contents/Resources/codex-cli/CodexCLI.app/Contents/MacOS/codex"
if [ -z "${CODEX_BIN:-}" ] && [ "$CODEX_MODEL" = "gpt-6.1-sol" ]; then
  if [ -x "$APP_CODEX" ]; then
    CODEX_BIN="$APP_CODEX"
  else
    echo "ERROR: gpt-6.1-sol 需要 ChatGPT.app 自带的 codex CLI，但不存在：$APP_CODEX" >&2
    exit 1
  fi
fi
CODEX_BIN="${CODEX_BIN:-codex}"

WS="$(cd "$(dirname "$0")/.." && pwd)"
export CODEX_HOME="${CODEX_HOME:-/tmp/codex-dsh-home}"
NAME="${1:?usage: run-codex.sh <run-name> <prompt-file> [extra codex args]}"
PROMPT_FILE="${2:?usage: run-codex.sh <run-name> <prompt-file> [extra codex args]}"
shift 2

TS="$(date +%Y%m%d-%H%M%S)"
LOG="$WS/.agent/logs/${TS}-${NAME}.log"
LAST="$WS/.agent/logs/${TS}-${NAME}.last.md"
mkdir -p "$WS/.agent/logs"
cd "$WS" || exit 1

# 每次运行前从用户自己的 ~/.codex/auth.json 同步最新 token。
# 原因：DSH 沙箱下 ~/.codex 不可写，codex 初始化会失败，所以用 /tmp 里的副本；
# 但 refresh token 会轮换，两份副本各刷一次就会互相吊销（2026-11-13 踩过），
# 因此统一以用户的 auth.json 为准，启动时覆盖副本。
if [ -f "$HOME/.codex/auth.json" ]; then
  mkdir -p "$CODEX_HOME"
  cp "$HOME/.codex/auth.json" "$CODEX_HOME/auth.json" 2>/dev/null \
    && chmod 600 "$CODEX_HOME/auth.json" 2>/dev/null
fi

PROMPT="$(cat "$PROMPT_FILE")"

{
  echo "### run:      $NAME"
  echo "### started:  $(date -u +%FT%TZ)"
  echo "### prompt:   $PROMPT_FILE"
  echo "### model:    ${CODEX_MODEL} (effort=${CODEX_EFFORT})"
  echo "### codex:    ${CODEX_BIN}"
  echo "### workspace:$WS"
} | tee "$LOG" >&2

CODEX_HOME="$CODEX_HOME" "$CODEX_BIN" exec \
  --ignore-user-config \
  --dangerously-bypass-approvals-and-sandbox \
  --skip-git-repo-check \
  --color never \
  -C "$WS" \
  -m "$CODEX_MODEL" \
  -c "model_reasoning_effort=\"$CODEX_EFFORT\"" \
  -o "$LAST" \
  "$@" \
  "$PROMPT" < /dev/null 2>&1 | tee -a "$LOG"
RC=${PIPESTATUS[0]}
echo "### exit:     $RC" | tee -a "$LOG"
echo "### log:      $LOG"
echo "### last:     $LAST"
exit "$RC"
