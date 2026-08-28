#!/usr/bin/env bash
# Set OPENROUTER_API_KEY for ddb1520@outlook.com OpenRouter account and restart pm2
#
# 1) Log in to https://openrouter.ai with ddb1520@outlook.com
# 2) Create API key: https://openrouter.ai/settings/keys
# 3) On Alibaba Cloud server (root):
#
#   OPENROUTER_API_KEY=sk-or-v1-YOUR_KEY bash -c "$(curl -fsSL https://cdn.jsdelivr.net/gh/leedh994-a11y/leedh994-a11y.github.io@cursor/sitp-gpt-ai-restore-fd54/scripts/aliyun-set-openrouter.sh)"
#
# Optional:
#   OPENROUTER_MODEL=openai/gpt-4o-mini
#   OPENROUTER_SITE_URL=https://yoursite.asia

set -euo pipefail

APP="${APP_DIR:-/opt/sitegpt}"
PORT="${PORT:-3456}"
KEY="${OPENROUTER_API_KEY:-}"
BRANCH="${BRANCH:-main}"
SKIP_DEPLOY="${SKIP_DEPLOY:-0}"

detect_nginx_port() {
  local p
  p="$(grep -rh "proxy_pass" /etc/nginx/ 2>/dev/null | grep -oE '127\.0\.0\.1:[0-9]+|localhost:[0-9]+' | grep -oE '[0-9]+$' | head -1 || true)"
  [ -n "$p" ] && echo "$p" && return
  if [ -f "$APP/.env" ]; then
    p="$(grep -E '^PORT=' "$APP/.env" | cut -d= -f2- || true)"
    [ -n "$p" ] && echo "$p" && return
  fi
  echo "3456"
}

log() { echo "[set-openrouter] $*"; }

set_env_var() {
  local file="$1"
  local name="$2"
  local value="$3"
  touch "$file"
  if grep -q "^${name}=" "$file" 2>/dev/null; then
    sed -i "s|^${name}=.*|${name}=${value}|" "$file"
  else
    echo "${name}=${value}" >> "$file"
  fi
}

verify_key() {
  local key="$1"
  log "Verifying OpenRouter key (credits)..."
  local body
  body=$(curl -sf "https://openrouter.ai/api/v1/auth/key" \
    -H "Authorization: Bearer ${key}" 2>/dev/null) || {
    log "ERROR: OpenRouter rejected this API key"
    return 1
  }
  echo "$body" | python3 -c "
import json,sys
d=json.load(sys.stdin)
data=d.get('data') or d
label=data.get('label','')
usage=data.get('usage',0)
limit=data.get('limit')
credit=data.get('credit_balance')
print(f'  Key label: {label}')
print(f'  Usage: {usage}')
if limit is not None: print(f'  Limit: {limit}')
if credit is not None: print(f'  Credit balance: {credit}')
" 2>/dev/null || echo "$body"
}

deploy_latest() {
  [ -d "$APP/.git" ] || return 0
  log "Pull latest code ($BRANCH)..."
  cd "$APP"
  git fetch origin "$BRANCH" 2>/dev/null || git fetch origin main
  git checkout "$BRANCH" 2>/dev/null || git checkout main
  git reset --hard "origin/$BRANCH" 2>/dev/null || git reset --hard "origin/main"
  npm install --omit=dev 2>/dev/null || true
}

main() {
  [ "$(id -u)" -eq 0 ] || { echo "请用 root 运行 / Run as root"; exit 1; }
  [ -n "$KEY" ] || {
    echo "缺少 OPENROUTER_API_KEY"
    echo ""
    echo "请用 ddb1520@outlook.com 登录 OpenRouter 创建 Key："
    echo "  https://openrouter.ai/settings/keys"
    echo ""
    echo "然后在服务器执行："
    echo "  OPENROUTER_API_KEY=sk-or-v1-xxx bash -c \"\$(curl -fsSL .../aliyun-set-openrouter.sh)\""
    exit 1
  }
  [ -d "$APP" ] || { echo "目录不存在: $APP"; exit 1; }

  PORT="$(detect_nginx_port)"
  log "Detected port: $PORT"

  verify_key "$KEY" || exit 1

  if [ "$SKIP_DEPLOY" != "1" ]; then
    deploy_latest
  else
    log "SKIP_DEPLOY=1 — only updating .env and restarting pm2"
  fi

  log "Writing OPENROUTER_API_KEY to $APP/.env (account: ddb1520@outlook.com)"
  set_env_var "$APP/.env" "OPENROUTER_API_KEY" "$KEY"
  set_env_var "$APP/.env" "OPENROUTER_SITE_URL" "${OPENROUTER_SITE_URL:-https://yoursite.asia}"
  set_env_var "$APP/.env" "OPENROUTER_SITE_NAME" "${OPENROUTER_SITE_NAME:-Sitp GPT}"
  set_env_var "$APP/.env" "OPENROUTER_MODEL" "${OPENROUTER_MODEL:-deepseek/deepseek-chat}"
  set_env_var "$APP/.env" "ORDER_NOTIFY_EMAIL" "ddb1520@outlook.com"

  if command -v pm2 >/dev/null 2>&1 && pm2 describe sitegpt >/dev/null 2>&1; then
    log "Restart pm2 sitegpt..."
    pm2 restart sitegpt
    pm2 save 2>/dev/null || true
    sleep 3
  elif command -v pm2 >/dev/null 2>&1; then
    log "Start pm2 sitegpt..."
    cd "$APP"
    PORT="$PORT" pm2 start server/index.js --name sitegpt --cwd "$APP"
    pm2 save 2>/dev/null || true
    sleep 3
  else
    log "WARN: pm2 not found — restart manually"
  fi

  log "Health:"
  curl -sf "http://127.0.0.1:${PORT}/api/health" && echo || log "WARN: health failed"

  log "AI test:"
  curl -sf -X POST "http://127.0.0.1:${PORT}/api/ai/assistant" \
    -H "Content-Type: application/json" \
    -d '{"message":"hello"}' | head -c 300 && echo

  log "Done. OpenRouter should now use ddb1520@outlook.com account key."
}

main "$@"
