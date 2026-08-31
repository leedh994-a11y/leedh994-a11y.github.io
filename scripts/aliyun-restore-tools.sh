#!/usr/bin/env bash
# Restore full Sitp GPT tools (60+ pages + API + OpenRouter AI) on Alibaba Cloud
# curl -fsSL https://cdn.jsdelivr.net/gh/leedh994-a11y/leedh994-a11y.github.io@main/scripts/aliyun-restore-tools.sh | bash

set -euo pipefail

APP="${APP_DIR:-/opt/sitegpt}"
BRANCH="${BRANCH:-main}"
REPO="${REPO:-https://github.com/leedh994-a11y/leedh994-a11y.github.io.git}"
TMP=""

log() { echo "[restore-tools] $*"; }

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

set_env_var() {
  local file="$1" name="$2" value="$3"
  touch "$file"
  if grep -q "^${name}=" "$file" 2>/dev/null; then
    sed -i "s|^${name}=.*|${name}=${value}|" "$file"
  else
    echo "${name}=${value}" >> "$file"
  fi
}

main() {
  [ "$(id -u)" -eq 0 ] || { echo "请用 root 运行 / Run as root"; exit 1; }

  echo "========== yoursite.asia — restore 60+ AI tools =========="
  command -v git >/dev/null 2>&1 || yum install -y git 2>/dev/null || dnf install -y git
  command -v node >/dev/null 2>&1 || { curl -fsSL https://rpm.nodesource.com/setup_20.x | bash -; yum install -y nodejs 2>/dev/null || dnf install -y nodejs; }
  command -v pm2 >/dev/null 2>&1 || npm install -g pm2
  command -v rsync >/dev/null 2>&1 || yum install -y rsync 2>/dev/null || dnf install -y rsync

  mkdir -p "$APP/server/data"
  PORT="$(detect_nginx_port)"
  log "App: $APP  Port: $PORT"

  if [ -d "$APP/.git" ]; then
    log "Pull latest ($BRANCH) in $APP..."
    cd "$APP"
    git fetch origin "$BRANCH"
    git reset --hard "origin/$BRANCH"
  else
    TMP="/var/tmp/yoursite-tools-restore-$$"
    rm -rf "$TMP"
    log "Full clone to $APP (branch $BRANCH)..."
    if ! git clone -b "$BRANCH" --depth 1 "$REPO" "$TMP" 2>/dev/null; then
      git clone -b "$BRANCH" --depth 1 "https://ghproxy.net/${REPO}" "$TMP"
    fi
    [ -d "$APP/server/data" ] && mkdir -p "$TMP/server/data" && cp -a "$APP/server/data/." "$TMP/server/data/" 2>/dev/null || true
    rsync -a --delete --exclude node_modules --exclude .git "$TMP/" "$APP/"
    rm -rf "$TMP"
    cd "$APP"
  fi

  TOOL_COUNT="$(find "$APP/tools" -name '*.html' 2>/dev/null | wc -l | tr -d ' ')"
  log "Tool pages on disk: $TOOL_COUNT (expected 60)"

  touch "$APP/.env"

  # Preserve secrets from existing .env when not passed inline
  _read_env() { grep -E "^${1}=" "$APP/.env" 2>/dev/null | cut -d= -f2- || true; }
  [ -z "${OPENROUTER_API_KEY:-}" ] && OPENROUTER_API_KEY="$(_read_env OPENROUTER_API_KEY)"
  [ -z "${PAYPAL_CLIENT_ID:-}" ] && PAYPAL_CLIENT_ID="$(_read_env PAYPAL_CLIENT_ID)"
  [ -z "${PAYPAL_CLIENT_SECRET:-}" ] && PAYPAL_CLIENT_SECRET="$(_read_env PAYPAL_CLIENT_SECRET)"
  [ -z "${SMTP_PASS:-}" ] && SMTP_PASS="$(_read_env SMTP_PASS)"

  set_env_var "$APP/.env" "PORT" "$PORT"
  set_env_var "$APP/.env" "PUBLIC_URL" "https://yoursite.asia"
  set_env_var "$APP/.env" "DATA_DIR" "./server/data"
  set_env_var "$APP/.env" "ORDER_NOTIFY_EMAIL" "ddb1520@outlook.com"

  if [ -n "${OPENROUTER_API_KEY:-}" ]; then
    set_env_var "$APP/.env" "OPENROUTER_API_KEY" "$OPENROUTER_API_KEY"
  fi
  if grep -q '^OPENROUTER_MODEL=' "$APP/.env" 2>/dev/null; then
    :
  else
    set_env_var "$APP/.env" "OPENROUTER_MODEL" "deepseek/deepseek-chat"
  fi
  if ! grep -q '^OPENROUTER_SITE_URL=' "$APP/.env" 2>/dev/null; then
    set_env_var "$APP/.env" "OPENROUTER_SITE_URL" "https://yoursite.asia"
  fi
  if ! grep -q '^OPENROUTER_SITE_NAME=' "$APP/.env" 2>/dev/null; then
    set_env_var "$APP/.env" "OPENROUTER_SITE_NAME" "Sitp GPT"
  fi

  if [ -n "${PAYPAL_CLIENT_ID:-}" ]; then
    set_env_var "$APP/.env" "PAYPAL_CLIENT_ID" "$PAYPAL_CLIENT_ID"
  fi
  if [ -n "${PAYPAL_CLIENT_SECRET:-}" ]; then
    set_env_var "$APP/.env" "PAYPAL_CLIENT_SECRET" "$PAYPAL_CLIENT_SECRET"
    set_env_var "$APP/.env" "PAYPAL_MODE" "live"
  fi
  if [ -n "${SMTP_PASS:-}" ]; then
    set_env_var "$APP/.env" "SMTP_PASS" "$SMTP_PASS"
  fi

  log "npm install..."
  cd "$APP"
  npm config set registry https://registry.npmmirror.com 2>/dev/null || true
  npm install --omit=dev

  log "Restart pm2 sitegpt on port $PORT..."
  pm2 delete sitegpt 2>/dev/null || true
  PORT="$PORT" pm2 start server/index.js --name sitegpt --cwd "$APP" --update-env
  pm2 save 2>/dev/null || true
  sleep 3

  log "Health check..."
  curl -sf "http://127.0.0.1:${PORT}/api/health" && echo ""

  log "Tool route check (no .html suffix)..."
  for slug in ai-blog-title-generator sitemap-checker convert-json-to-markdown; do
    code="$(curl -s -o /dev/null -w '%{http_code}' "http://127.0.0.1:${PORT}/tools/${slug}")"
    log "  /tools/${slug} => HTTP $code"
  done

  log "AI generate check..."
  curl -sf -X POST "http://127.0.0.1:${PORT}/api/ai/generate" \
    -H "Content-Type: application/json" \
    -d '{"type":"blog-title","input":"global SEO","options":{"count":3}}' | head -c 200 && echo ""

  log "PayPal check..."
  curl -sf "http://127.0.0.1:${PORT}/api/paypal/status" | head -c 200 && echo "" || log "WARN: paypal status failed"

  log "MCP check..."
  if curl -sf "http://127.0.0.1:${PORT}/api/mcp/info" | head -c 300; then
    echo ""
  else
    log "WARN: /api/mcp/info not available (old build?)"
  fi

  PUB="$(curl -s -o /dev/null -w '%{http_code}' https://yoursite.asia/tools/ai-prompt-generator 2>/dev/null || echo 000)"
  log "Public https://yoursite.asia/tools/ai-prompt-generator => HTTP $PUB"

  MCP_PUB="$(curl -s -o /dev/null -w '%{http_code}' https://yoursite.asia/api/mcp/info 2>/dev/null || echo 000)"
  log "Public https://yoursite.asia/api/mcp/info => HTTP $MCP_PUB"

  log "Done. All $TOOL_COUNT tools + API live at https://yoursite.asia/tools/*"
}

main "$@"
