#!/usr/bin/env bash
# Write PayPal + OpenRouter (and optional SMTP) to /opt/sitegpt/.env and restart pm2.
#
# On Alibaba Cloud (root):
#   PAYPAL_CLIENT_ID=xxx PAYPAL_CLIENT_SECRET=xxx \
#   OPENROUTER_API_KEY=sk-or-v1-xxx \
#   bash -c "$(curl -fsSL https://cdn.jsdelivr.net/gh/leedh994-a11y/leedh994-a11y.github.io@main/scripts/aliyun-set-production-env.sh)"

set -euo pipefail

APP="${APP_DIR:-/opt/sitegpt}"
PORT="${PORT:-}"

log() { echo "[set-production-env] $*"; }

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

verify_paypal() {
  local id="$1" secret="$2"
  log "Verifying PayPal (live)..."
  local body
  body=$(curl -sf -X POST "https://api-m.paypal.com/v1/oauth2/token" \
    -u "${id}:${secret}" \
    -H "Content-Type: application/x-www-form-urlencoded" \
    -d "grant_type=client_credentials" 2>/dev/null) || {
    log "ERROR: PayPal live authentication failed"
    return 1
  }
  echo "$body" | python3 -c "import json,sys; d=json.load(sys.stdin); print('  PayPal token OK, app_id:', d.get('app_id','?'))" 2>/dev/null || echo "$body" | head -c 120
}

verify_openrouter() {
  local key="$1"
  [ -n "$key" ] || return 0
  log "Verifying OpenRouter key..."
  curl -sf "https://openrouter.ai/api/v1/auth/key" -H "Authorization: Bearer ${key}" >/dev/null || {
    log "ERROR: OpenRouter rejected API key"
    return 1
  }
  log "  OpenRouter key OK"
}

main() {
  [ "$(id -u)" -eq 0 ] || { echo "请用 root 运行"; exit 1; }
  [ -d "$APP" ] || { echo "目录不存在: $APP"; exit 1; }

  PORT="${PORT:-$(detect_nginx_port)}"
  log "App: $APP  Port: $PORT"

  local paypal_id="${PAYPAL_CLIENT_ID:-}"
  local paypal_secret="${PAYPAL_CLIENT_SECRET:-}"
  local or_key="${OPENROUTER_API_KEY:-}"

  [ -n "$paypal_id" ] && [ -n "$paypal_secret" ] || {
    echo "需要 PAYPAL_CLIENT_ID 和 PAYPAL_CLIENT_SECRET"
    exit 1
  }

  verify_paypal "$paypal_id" "$paypal_secret" || exit 1
  [ -n "$or_key" ] && verify_openrouter "$or_key" || true

  touch "$APP/.env"
  set_env_var "$APP/.env" "PORT" "$PORT"
  set_env_var "$APP/.env" "PUBLIC_URL" "https://yoursite.asia"
  set_env_var "$APP/.env" "DATA_DIR" "./server/data"
  set_env_var "$APP/.env" "ORDER_NOTIFY_EMAIL" "ddb1520@outlook.com"
  set_env_var "$APP/.env" "PAYPAL_CLIENT_ID" "$paypal_id"
  set_env_var "$APP/.env" "PAYPAL_CLIENT_SECRET" "$paypal_secret"
  set_env_var "$APP/.env" "PAYPAL_MODE" "live"

  if [ -n "$or_key" ]; then
    set_env_var "$APP/.env" "OPENROUTER_API_KEY" "$or_key"
    set_env_var "$APP/.env" "OPENROUTER_MODEL" "${OPENROUTER_MODEL:-deepseek/deepseek-chat}"
    set_env_var "$APP/.env" "OPENROUTER_SITE_URL" "https://yoursite.asia"
    set_env_var "$APP/.env" "OPENROUTER_SITE_NAME" "Sitp GPT"
  fi

  if [ -n "${SMTP_PASS:-}" ]; then
    set_env_var "$APP/.env" "SMTP_PASS" "$SMTP_PASS"
    set_env_var "$APP/.env" "SMTP_HOST" "${SMTP_HOST:-smtp.gmail.com}"
    set_env_var "$APP/.env" "SMTP_PORT" "${SMTP_PORT:-587}"
    set_env_var "$APP/.env" "SMTP_USER" "${SMTP_USER:-LeeDh994@gmail.com}"
    set_env_var "$APP/.env" "SMTP_FROM" "${SMTP_FROM:-LeeDh994@gmail.com}"
  fi

  log "Restart pm2 sitegpt..."
  if command -v pm2 >/dev/null 2>&1 && pm2 describe sitegpt >/dev/null 2>&1; then
    pm2 restart sitegpt --update-env
  else
    cd "$APP"
    PORT="$PORT" pm2 start server/index.js --name sitegpt --cwd "$APP" --update-env
  fi
  pm2 save 2>/dev/null || true
  sleep 3

  log "Health: $(curl -sf "http://127.0.0.1:${PORT}/api/health" || echo FAIL)"
  log "PayPal: $(curl -sf "http://127.0.0.1:${PORT}/api/paypal/status" | head -c 200 || echo FAIL)"
  log "OpenRouter: $(curl -sf "http://127.0.0.1:${PORT}/api/openrouter/config" || echo FAIL)"
  log "Done."
}

main "$@"
